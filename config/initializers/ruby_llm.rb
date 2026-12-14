RubyLLM.configure do |config|
  config.gemini_api_key = ENV["GEMINI_API_KEY"] if ENV["GEMINI_API_KEY"].present?
  config.ollama_api_base = ENV["OLLAMA_API_BASE"] if ENV["OLLAMA_API_BASE"].present?
  config.ollama_api_key = ENV["OLLAMA_API_KEY"] if ENV["OLLAMA_API_KEY"].present?
end

provider = ENV["IA_PROVIDER"]&.to_sym || :gemini

case provider
when :gemini
  if ENV["GEMINI_API_KEY"].blank?
    Rails.logger.warn("GEMINI_API_KEY no está configurada: las respuestas de IA fallarán.")
  end
when :ollama
  if ENV["OLLAMA_API_BASE"].blank?
    Rails.logger.warn("OLLAMA_API_BASE no está configurada: las respuestas de IA fallarán.")
  end
end
