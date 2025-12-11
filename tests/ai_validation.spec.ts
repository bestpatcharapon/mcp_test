import { test, expect } from "@playwright/test";
import fs from "fs";
import path from "path";

// 1. Read Mock Data
const mockDataPath = path.join(__dirname, "../mock_users.json");
const mockUsers = JSON.parse(fs.readFileSync(mockDataPath, "utf-8"));

test.describe("AI-Driven E2E Validation", () => {
  test.beforeEach(async ({ page }) => {
    await page.goto("/");
    await expect(page.locator(".logo-text")).toBeVisible();
  });

  test("Should accept natural language query and return correct data", async ({
    page,
  }) => {
    // Pick the first user
    const targetUser = mockUsers[0];
    const question = `What is the position of the employee with email ${targetUser.email}?`;

    console.log(`Asking: ${question}`);

    // Input the question
    await page.fill("#messageInput", question);
    await page.click("#sendBtn");

    // Wait for the response
    // The assistant's response usually takes a bit of time (network + LLM)
    // We wait for a "message assistant" div that contains the user's name or role
    const responseLocator = page.locator(".message.assistant").last();

    // Increase timeout for LLM
    await expect(responseLocator).toBeVisible({ timeout: 15000 });

    // We expect the bot (or the tool result) to mention the User's Name and probably Role
    // Since we seeded it, the DB query should find "Somchai" if we ask for Somchai.
    // Wait, targetUser is dynamic.

    // Note: The bot might use the Tool, which shows "Tool Result: database_query"
    // Or it might answer directly.
    // We check if the text contains the expected First Name.
    await expect(responseLocator).toContainText(targetUser.first_name, {
      ignoreCase: true,
    });
    await expect(responseLocator).toContainText(targetUser.role, {
      ignoreCase: true,
    });
  });
});
