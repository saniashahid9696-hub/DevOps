
const express = require("express");

const app = express();

const PORT = process.env.PORT || 3000;

// Middleware: Log every incoming request
app.use((req, res, next) => {
    console.log(JSON.stringify({
        timestamp: new Date().toISOString(),
        level: "info",
        message: "incoming_request",
        method: req.method,
        path: req.path
    }));
    next();
});

// Health endpoint
app.get("/health", (req, res) => {
    res.status(200).json({
        status: "healthy",
        service: "notify-svc"
    });
});

// Notification endpoint
app.get("/notify", (req, res) => {
    console.log("Notification request received");

    res.status(200).json({
        message: "Notification service is running"
    });
});

// Start server when executed directly
if (require.main === module) {
    const server = app.listen(PORT, "0.0.0.0", () => {
        console.log(JSON.stringify({
            timestamp: new Date().toISOString(),
            level: "info",
            message: "server_started",
            port: Number(PORT)
        }));
    });

    const shutdown = (signal) => {
        console.log(JSON.stringify({
            timestamp: new Date().toISOString(),
            level: "info",
            message: "server_shutdown_started",
            signal
        }));
        server.close(() => process.exit(0));
    };

    process.on("SIGTERM", () => shutdown("SIGTERM"));
    process.on("SIGINT", () => shutdown("SIGINT"));
}

module.exports = app;
