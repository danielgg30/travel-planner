RubyLLM.configure do |config|
  # Gemini es el único proveedor de IA de la app.
  config.gemini_api_key = ENV["GEMINI_API_KEY"]
end

if Rails.env.production? && ENV["GEMINI_API_KEY"].blank?
  Rails.logger.warn("GEMINI_API_KEY no está configurada: las respuestas de IA fallarán.")
end
