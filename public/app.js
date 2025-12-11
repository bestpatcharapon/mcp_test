// MCP Data Bridge - Chat Application

const API_BASE = "";
let currentProvider = "groq";
let messages = [];
let currentTool = null;

// Initialize app
document.addEventListener("DOMContentLoaded", () => {
  loadProviders();
  checkServerStatus();
  autoResizeTextarea();
});

// Load LLM providers
async function loadProviders() {
  try {
    const response = await fetch(`${API_BASE}/api/v1/llm/providers`);
    const data = await response.json();

    const providerList = document.getElementById("providerList");
    providerList.innerHTML = "";

    data.all.forEach((provider) => {
      const div = document.createElement("div");
      div.className = `provider-item ${
        provider.available ? "" : "unavailable"
      } ${provider.name === currentProvider ? "active" : ""}`;
      div.innerHTML = `
        <span class="provider-badge ${
          provider.available ? "available" : ""
        }"></span>
        <span class="provider-name">${getProviderDisplayName(
          provider.name
        )}</span>
      `;

      if (provider.available) {
        div.onclick = () => selectProvider(provider.name);
      }

      providerList.appendChild(div);
    });

    // Set first available provider as default if current is unavailable
    const available = data.available;
    if (available.length > 0 && !available.includes(currentProvider)) {
      selectProvider(available[0]);
    }
  } catch (error) {
    console.error("Failed to load providers:", error);
  }
}

function getProviderDisplayName(name) {
  const names = {
    claude: "Claude",
    chatgpt: "ChatGPT",
    deepseek: "Deepseek",
    gemini: "Gemini",
    groq: "Groq (Llama 3.1)",
  };
  return names[name] || name;
}

function selectProvider(name) {
  currentProvider = name;

  // Update UI
  document.querySelectorAll(".provider-item").forEach((el) => {
    el.classList.remove("active");
    if (
      el
        .querySelector(".provider-name")
        .textContent.toLowerCase()
        .includes(name)
    ) {
      el.classList.add("active");
    }
  });

  document.getElementById("currentModel").textContent =
    getProviderDisplayName(name);
}

// Check server status
async function checkServerStatus() {
  const statusDot = document.getElementById("statusDot");
  const statusText = document.getElementById("statusText");

  try {
    const response = await fetch(`${API_BASE}/api/v1/mcp/status`);
    if (response.ok) {
      statusDot.classList.add("connected");
      statusText.textContent = "Server Connected";
    } else {
      throw new Error("Server error");
    }
  } catch (error) {
    statusDot.classList.remove("connected");
    statusText.textContent = "Server Offline";
  }
}

// Auto-resize textarea
function autoResizeTextarea() {
  const textarea = document.getElementById("messageInput");
  textarea.addEventListener("input", () => {
    textarea.style.height = "auto";
    textarea.style.height = Math.min(textarea.scrollHeight, 150) + "px";
  });
}

// Handle key down
function handleKeyDown(event) {
  if (event.key === "Enter" && !event.shiftKey) {
    event.preventDefault();
    sendMessage();
  }
}

// Send message
async function sendMessage() {
  const input = document.getElementById("messageInput");
  const text = input.value.trim();

  if (!text) return;

  // Clear input
  input.value = "";
  input.style.height = "auto";

  // Hide welcome message
  const welcome = document.querySelector(".welcome-message");
  if (welcome) welcome.remove();

  // Add user message
  addMessage("user", text);
  messages.push({ role: "user", content: text });

  // Show typing indicator
  showTypingIndicator();

  try {
    const response = await fetch(`${API_BASE}/api/v1/llm/chat`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        provider: currentProvider,
        messages: messages,
      }),
    });

    const data = await response.json();

    // Hide typing indicator
    hideTypingIndicator();

    if (data.error) {
      addMessage("assistant", `❌ Error: ${JSON.stringify(data.error)}`);
    } else {
      addMessage("assistant", data.content);
      messages.push({ role: "assistant", content: data.content });
    }
  } catch (error) {
    hideTypingIndicator();
    addMessage("assistant", `❌ Connection error: ${error.message}`);
  }
}

// Send quick message
function sendQuickMessage(text) {
  document.getElementById("messageInput").value = text;
  sendMessage();
}

// Add message to container
function addMessage(role, content) {
  const container = document.getElementById("messagesContainer");

  const messageDiv = document.createElement("div");
  messageDiv.className = `message ${role}`;

  const avatar = role === "user" ? "👤" : "🤖";

  messageDiv.innerHTML = `
    <div class="message-avatar">${avatar}</div>
    <div class="message-content">${formatContent(content)}</div>
  `;

  container.appendChild(messageDiv);
  container.scrollTop = container.scrollHeight;
}

// Format content with code blocks
function formatContent(content) {
  // Configure marked if needed (optional)
  // marked.setOptions({ ... });

  // Use marked to parse Markdown
  try {
    return marked.parse(content);
  } catch (e) {
    console.error("Markdown parsing error:", e);
    return content;
  }
}

// Typing indicator
function showTypingIndicator() {
  const container = document.getElementById("messagesContainer");

  const typingDiv = document.createElement("div");
  typingDiv.className = "message assistant";
  typingDiv.id = "typingIndicator";
  typingDiv.innerHTML = `
    <div class="message-avatar">🤖</div>
    <div class="message-content">
      <div class="typing-indicator">
        <span></span>
        <span></span>
        <span></span>
      </div>
    </div>
  `;

  container.appendChild(typingDiv);
  container.scrollTop = container.scrollHeight;
}

function hideTypingIndicator() {
  const indicator = document.getElementById("typingIndicator");
  if (indicator) indicator.remove();
}

// Clear chat
function clearChat() {
  messages = [];
  const container = document.getElementById("messagesContainer");
  container.innerHTML = `
    <div class="welcome-message">
      <div class="welcome-icon">🤖</div>
      <h2>ยินดีต้อนรับสู่ MCP Data Bridge</h2>
      <p>เลือก LLM provider และเริ่มสนทนา หรือใช้ MCP Tools เพื่อดึงข้อมูล</p>
      <div class="quick-actions">
        <button onclick="sendQuickMessage('แนะนำตัวเองหน่อย')">👋 แนะนำตัวเอง</button>
        <button onclick="sendQuickMessage('ช่วยค้นหาข้อมูลพนักงานให้หน่อย')">👥 ค้นหาพนักงาน</button>
        <button onclick="sendQuickMessage('สภาพอากาศวันนี้เป็นยังไง')">🌤️ สภาพอากาศ</button>
      </div>
    </div>
  `;
}

// Tool Modal
function openToolModal(toolName) {
  currentTool = toolName;
  const modal = document.getElementById("toolModal");
  const title = document.getElementById("modalTitle");
  const body = document.getElementById("modalBody");

  const toolConfigs = {
    azure_devops: {
      title: "🚀 Azure DevOps",
      fields: `
        <div class="form-group">
          <label>Operation</label>
          <select id="toolOp">
            <option value="list_projects">List Projects</option>
            <option value="get_current_sprint">Current Sprint</option>
            <option value="list_work_items">List Work Items</option>
            <option value="list_repositories">List Repos</option>
          </select>
        </div>
        <div class="form-group">
          <label>Project (Optional)</label>
          <input type="text" id="toolProject" placeholder="Banana Test Engineer">
        </div>
        <div class="form-group">
          <label>Assignee (for Work Items)</label>
          <input type="text" id="toolAssignee" placeholder="e.g., Patcharapon">
        </div>
      `,
    },
    database_query: {
      title: "🗄️ Database Query",
      fields: `
        <div class="form-group">
          <label>Table</label>
          <select id="toolTable">
            <option value="employees">Employees</option>
            <option value="banana_offices">Banana Offices</option>
            <option value="documents">Documents</option>
          </select>
        </div>
        <div class="form-group">
          <label>Limit</label>
          <input type="number" id="toolLimit" value="10" min="1" max="100">
        </div>
        <div class="form-group">
          <label>Department (optional)</label>
          <input type="text" id="toolDepartment" placeholder="e.g., Engineering">
        </div>
      `,
    },
    azure_data: {
      title: "☁️ Azure Data",
      fields: `
        <div class="form-group">
          <label>Service</label>
          <select id="toolService">
            <option value="blob">Blob Storage</option>
            <option value="sql">SQL Database</option>
            <option value="cosmos">Cosmos DB</option>
          </select>
        </div>
        <div class="form-group">
          <label>Operation</label>
          <select id="toolOperation">
            <option value="list">List</option>
            <option value="get">Get</option>
            <option value="query">Query</option>
          </select>
        </div>
      `,
    },
    external_api: {
      title: "🌐 External API",
      fields: `
        <div class="form-group">
          <label>API</label>
          <select id="toolApi">
            <option value="weather">Weather</option>
            <option value="currency">Currency Exchange</option>
            <option value="news">News</option>
          </select>
        </div>
        <div class="form-group">
          <label>Location / Query</label>
          <input type="text" id="toolQuery" placeholder="e.g., Bangkok" value="Bangkok">
        </div>
      `,
    },
  };

  const config = toolConfigs[toolName];
  title.textContent = config.title;
  body.innerHTML = config.fields;

  modal.classList.add("active");
}

function closeToolModal() {
  const modal = document.getElementById("toolModal");
  modal.classList.remove("active");
  currentTool = null;
}

async function executeToolFromModal() {
  if (!currentTool) return;

  let args = {};

  switch (currentTool) {
    case "database_query":
      args = {
        table: document.getElementById("toolTable").value,
        filters: {
          limit: parseInt(document.getElementById("toolLimit").value) || 10,
        },
      };
      const dept = document.getElementById("toolDepartment").value.trim();
      if (dept) args.filters.department = dept;
      break;

    case "azure_devops":
      args = {
        operation: document.getElementById("toolOp").value,
      };

      const project = document.getElementById("toolProject").value.trim();
      if (project) args.project = project;

      const assignee = document.getElementById("toolAssignee").value.trim();
      if (assignee) args.assigned_to = assignee;
      break;

    case "azure_data":
      args = {
        service: document.getElementById("toolService").value,
        operation: document.getElementById("toolOperation").value,
      };
      break;

    case "external_api":
      const api = document.getElementById("toolApi").value;
      args = {
        api_name: api,
        params: {},
      };
      const query = document.getElementById("toolQuery").value.trim();
      if (api === "weather") args.params.location = query || "Bangkok";
      if (api === "currency") {
        args.params.from_currency = "USD";
        args.params.to_currency = "THB";
      }
      if (api === "news") args.params.query = query || "technology";
      break;
  }

  closeToolModal();

  // Hide welcome message
  const welcome = document.querySelector(".welcome-message");
  if (welcome) welcome.remove();

  // Show executing message
  addMessage("user", `🔧 Executing tool: ${currentTool}`);
  showTypingIndicator();

  try {
    const response = await fetch(
      `${API_BASE}/api/v1/mcp/tools/${currentTool}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ args }),
      }
    );

    const data = await response.json();

    hideTypingIndicator();

    // Format result
    const resultContent = `
📊 **Tool Result: ${currentTool}**

\`\`\`json
${JSON.stringify(data.result, null, 2)}
\`\`\`
    `;

    addMessage("assistant", resultContent);
  } catch (error) {
    hideTypingIndicator();
    addMessage("assistant", `❌ Tool execution failed: ${error.message}`);
  }
}

// Refresh providers every 30 seconds
setInterval(loadProviders, 30000);
setInterval(checkServerStatus, 30000);
