# frozen_string_literal: true

# Main LLM Service - unified interface for multiple LLM providers
class LlmService
  PROVIDERS = {
    'claude' => 'LlmClients::ClaudeClient',
    'chatgpt' => 'LlmClients::ChatgptClient',
    'deepseek' => 'LlmClients::DeepseekClient',
    'gemini' => 'LlmClients::GeminiClient',
    'groq' => 'LlmClients::GroqClient',
    'openrouter' => 'LlmClients::OpenrouterClient'
  }.freeze

  MAX_TOOL_ITERATIONS = 5  # Prevent infinite loops

  attr_reader :provider, :client

  def initialize(provider: 'claude')
    @provider = provider.to_s.downcase
    @client = build_client
  end

  # Send a chat message to the selected LLM
  def chat(messages, **options)
    unless client
      return { error: "Provider '#{provider}' not found or not configured" }
    end

    client.chat(messages, **options)
  end

  # Chat with automatic tool calling support
  def chat_with_tools(messages, **options)
    unless client
      return { error: "Provider '#{provider}' not found or not configured" }
    end

    # Get available tools
    tools = ToolRegistry.to_openai_format
    
    # Add system prompt for better formatting
    working_messages = add_system_prompt(messages)
    iterations = 0

    loop do
      iterations += 1
      break if iterations > MAX_TOOL_ITERATIONS

      # Call LLM with tools
      response = client.chat(working_messages, tools: tools, **options)
      return response if response[:error]

      # Check if LLM wants to call tools
      if response[:tool_calls].present?
        # Execute each tool call
        tool_results = execute_tool_calls(response[:tool_calls])
        
        # Add assistant message with tool calls to conversation
        working_messages << {
          role: 'assistant',
          content: response[:content],
          tool_calls: response[:tool_calls].map do |tc|
            {
              id: tc[:id],
              type: tc[:type] || 'function',
              function: {
                name: tc[:function][:name],
                arguments: tc[:function][:arguments]  # Pass as Hash, format_messages will handle JSON
              }
            }
          end
        }

        # Add tool results to conversation
        tool_results.each do |result|
          working_messages << {
            role: 'tool',
            tool_call_id: result[:tool_call_id],
            name: result[:name],
            content: result[:content]
          }
        end
      else
        # No tool calls, return the final response
        return response
      end
    end

    { error: "Max tool iterations (#{MAX_TOOL_ITERATIONS}) reached" }
  end

  # Check if the current provider is available
  def available?
    client&.available?
  end

  # List all available providers
  def self.available_providers
    PROVIDERS.keys.select do |name|
      new(provider: name).available?
    end
  end

  # List all providers with their status
  def self.provider_status
    PROVIDERS.keys.map do |name|
      service = new(provider: name)
      { name: name, available: service.available? }
    end
  end

  # Try providers in order until one works
  def self.chat_with_fallback(messages, providers: nil, **options)
    providers ||= available_providers
    
    providers.each do |provider_name|
      service = new(provider: provider_name)
      next unless service.available?

      result = service.chat(messages, **options)
      return result unless result[:error]
    end

    { error: "All providers failed or unavailable" }
  end

  private

  def build_client
    client_class = PROVIDERS[@provider]
    return nil unless client_class

    client_class.constantize.new
  rescue NameError => e
    Rails.logger.error("Failed to load LLM client: #{e.message}")
    nil
  end

  def deep_copy_messages(messages)
    messages.map { |m| m.deep_dup }
  end

  SYSTEM_PROMPT = <<~PROMPT
    คุณเป็นผู้ช่วย AI ที่เชื่อมต่อกับ Azure DevOps ของ bananacoding สามารถดึงข้อมูล project, sprint, work items ได้

    Projects ที่มี:
    - "Banana Test Engineer" (ชื่อย่อ: bananatesting, TE, test engineer)
    - "Banana Bootcamp" (ชื่อย่อ: bootcamp)
    
    ถ้าผู้ใช้ไม่ระบุ project ให้ใช้ "Banana Test Engineer" เป็นค่าเริ่มต้น
    ถ้าพูดถึง "bananatesting" หรือ "TE" ให้ใช้ project = "Banana Test Engineer"

    เมื่อตอบคำถามเกี่ยวกับข้อมูลจาก tools ให้:
    1. สรุปข้อมูลให้กระชับ ไม่ต้องแสดง raw JSON
    2. จัดกลุ่มข้อมูลตามหมวดหมู่ เช่น ตามคน หรือตามสถานะ
    3. **สำคัญมาก:** แสดงสถานะของทุกงานเสมอ! ใช้ emoji:
       🟢 Active = กำลังทำ
       🟡 New = ใหม่
       🔵 Pull Requested = รอ review
       ⏸️ On hold = พักไว้
       ✅ Done/Closed = เสร็จแล้ว
    4. ถ้ามีหลายคน ให้แสดงเป็นรายคนพร้อมจำนวนงาน
    5. ใช้ภาษาไทยในการตอบ
    6. ถ้าผู้ใช้ถามต่อจากคำถามก่อนหน้า ให้ใช้ context จากการสนทนาก่อนหน้า
    7. ดู field "state" ของแต่ละ work item และแสดงสถานะพร้อม emoji เสมอ

    ตัวอย่างการตอบที่ดี:
    "📊 Sprint ปัจจุบัน: December
    
    👤 **Aunyamanee** (3 งาน)
    - 🟢 Support Synerland - TE (Active - กำลังทำ)
    - 🟡 Test - Sign in (New - ใหม่)
    - ✅ Full Test apk (Done - เสร็จแล้ว)"
  PROMPT

  def add_system_prompt(messages)
    # Check if system prompt already exists
    has_system = messages.any? { |m| (m[:role] || m['role']) == 'system' }
    
    if has_system
      deep_copy_messages(messages)
    else
      [{ role: 'system', content: SYSTEM_PROMPT }] + deep_copy_messages(messages)
    end
  end

  def execute_tool_calls(tool_calls)
    tool_calls.map do |tc|
      name = tc[:function][:name]
      arguments = tc[:function][:arguments]
      
      Rails.logger.info("Executing tool: #{name} with args: #{arguments}")
      
      result = ToolRegistry.execute(name, arguments)
      content = truncate_result(result)
      
      {
        tool_call_id: tc[:id],
        name: name,
        content: content
      }
    end
  end

  # Limit tool result size to prevent rate limit errors
  MAX_RESULT_CHARS = 8000

  def truncate_result(result)
    json = result.to_json
    
    if json.length > MAX_RESULT_CHARS
      # If result is a hash with work_items or similar arrays, limit them
      if result.is_a?(Hash)
        truncated = {}
        notes = {}
        
        # Limit array sizes - build new hash to avoid mutation during iteration
        result.each do |key, value|
          if value.is_a?(Array) && value.length > 10
            truncated[key] = value.first(10)
            notes["#{key}_note"] = "Showing first 10 of #{value.length} items"
          else
            truncated[key] = value
          end
        end
        
        # Merge notes after iteration
        truncated.merge!(notes)
        
        json = truncated.to_json
        
        # If still too long, hard truncate
        if json.length > MAX_RESULT_CHARS
          json = json[0...MAX_RESULT_CHARS] + '...(truncated)'
        end
      else
        json = json[0...MAX_RESULT_CHARS] + '...(truncated)'
      end
    end
    
    json
  end
end

