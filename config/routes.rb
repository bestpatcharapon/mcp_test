Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # API routes
  namespace :api do
    namespace :v1 do
      # MCP endpoints
      get 'mcp/status', to: 'mcp#status'
      post 'mcp/tools/:tool_name', to: 'mcp#execute_tool'

      # LLM endpoints
      get 'llm/providers', to: 'llm#providers'
      post 'llm/chat', to: 'llm#chat'
      post 'llm/chat_with_fallback', to: 'llm#chat_with_fallback'
    end
  end

  # Root path - API info
  root to: proc { [200, { 'Content-Type' => 'application/json' }, [{ 
    name: 'MCP Data Bridge Server',
    version: '1.0.0',
    endpoints: {
      health: '/up',
      mcp_status: '/api/v1/mcp/status',
      llm_providers: '/api/v1/llm/providers',
      llm_chat: '/api/v1/llm/chat'
    }
  }.to_json]] }
end

