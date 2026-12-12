RubyLLM.configure do |config|
  config.ollama_api_base = ENV.fetch("OLLAMA_API_BASE", "http://localhost:11434/v1")
  config.ollama_api_key = ENV.fetch("OLLAMA_API_KEY", nil)

  if ENV["IA_PROVIDER"] == "gemini"
    config.gemini_api_key = ENV.fetch("GEMINI_API_KEY", nil)
  end
end
