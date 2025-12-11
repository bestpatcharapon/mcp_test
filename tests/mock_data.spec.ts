import { test, expect } from "@playwright/test";
import fs from "fs";
import path from "path";

// 1. Read the Mock Data
const mockDataPath = path.join(__dirname, "../mock_users.json");
const mockUsers = JSON.parse(fs.readFileSync(mockDataPath, "utf-8"));

test.describe("Data-Driven Chat Test", () => {
  test.beforeEach(async ({ page }) => {
    // Go to the app before each test
    await page.goto("/");
    // Wait for initial load
    await expect(page.locator(".logo-text")).toBeVisible();
  });

  // 2. Iterate through each user in the mock data
  for (const [index, user] of mockUsers.entries()) {
    test(`[User ${index + 1}] Should allow interaction for ${
      user.first_name
    } (${user.role})`, async ({ page }) => {
      const message = `Hello, my name is ${user.first_name} and I am a ${user.role}. My email is ${user.email}.`;

      // 3. Type the message
      await page.fill("#messageInput", message);

      // 4. Send the message
      await page.click("#sendBtn");

      // 5. Verify the message appears in the chat container
      // We look for the exact text we just sent
      await expect(page.locator(".messages-container")).toContainText(message);

      // Optional: Wait a bit to see it visually (for demo purposes)
      // await page.waitForTimeout(1000);
    });
  }
});
