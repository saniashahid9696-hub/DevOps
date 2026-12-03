const request = require("supertest");
const app = require("../server");

describe("Notification Service API", () => {
    afterEach(() => {
        jest.restoreAllMocks();
    });

    test("GET /health should return healthy status", async () => {
        const response = await request(app).get("/health");

        expect(response.status).toBe(200);
        expect(response.body.status).toBe("healthy");
        expect(response.body.service).toBe("notify-svc");
    });

    test("GET /notify should return notification message", async () => {
        const response = await request(app).get("/notify");

        expect(response.status).toBe(200);
        expect(response.body.message).toBe(
            "Notification service is running"
        );
    });

    test("Every incoming request should be logged", async () => {
        const logger = jest.spyOn(console, "log").mockImplementation(() => {});

        await request(app).get("/health");

        expect(logger).toHaveBeenCalled();
        const logEvent = JSON.parse(logger.mock.calls[0][0]);
        expect(logEvent.method).toBe("GET");
        expect(logEvent.path).toBe("/health");
        expect(logEvent.message).toBe("incoming_request");
    });
});
