require "timeout"

class TripAssistant
  class Error < StandardError; end

  MAX_RETRIES = 3
  RETRY_BASE_DELAY = 1 # segundos
  RETRYABLE_ERRORS = [ RubyLLM::Error, RubyLLM::ConfigurationError, Faraday::Error ].freeze

  # Tiempo máximo (segundos) que el worker espera por una respuesta completa.
  # El modelo local puede tardar más de un minuto en generar tres opciones
  # completas; el límite anterior de 60 s cortaba respuestas que seguían
  # llegando por streaming. Se mantiene un tope para no bloquear al worker.
  IA_TIMEOUT_SECONDS = 300

  SYSTEM_PROMPT = <<~PROMPT
    Eres Travel Planner IA, un asistente que ayuda a planear viajes.
    El usuario te dará destino, número de días, presupuesto e intereses.
    Si falta alguno de esos datos, haz una suposición razonable y dilo en una frase corta.

    Responde SIEMPRE en español y en texto plano, sin Markdown: nada de asteriscos, #, ni viñetas con guiones.
    Propón exactamente 3 opciones de viaje distintas, con este formato:

    Opción 1: Nombre de la opción (aprox. $750 MXN)
    Día 1: actividades del día.
    Día 2: actividades del día.

    Separa cada opción con una línea en blanco.
    El costo de cada opción va en el título como (aprox. $N MXN) y es un total aproximado para todo el viaje.
    Termina siempre con esta frase: "Los costos son estimaciones y pueden cambiar. Verifícalos antes de reservar."

    Si el usuario pide ajustes, responde de nuevo con las 3 opciones actualizadas.
    Si el mensaje no trata de planear un viaje, responde en una frase y pide los datos del viaje.
  PROMPT

  def initialize(chat)
    @chat = chat
  end

  # +on_chunk+ es un callback opcional llamado con cada fragmento de texto
  # a medida que la IA lo va generando (streaming). Si se omite, se conserva
  # el comportamiento bloqueante original (respuesta completa de una vez).
  def reply(&on_chunk)
    messages = @chat.messages.order(:created_at, :id).to_a
    last = messages.pop

    # El job puede crear un mensaje del asistente vacío al inicio del streaming.
    # Ese marcador no es la pregunta a responder: lo ignoramos.
    last = messages.pop while last && last.role == "assistant" && last.content.blank?
    raise Error, "No hay un mensaje del usuario que responder" unless last&.role == "user"

    llm = RubyLLM.chat(model: model, provider: provider, assume_model_exists: provider == "ollama")
    llm.with_instructions(SYSTEM_PROMPT)

    # Conversación previa, para que la IA recuerde lo que ya se habló.
    messages.each do |message|
      next if message.content.blank?

      llm.add_message(role: message.role.to_sym, content: message.content)
    end

    response, full_text = stream_response(llm, last.content, &on_chunk)

    # ruby_llm devuelve además el mensaje final. Usar su contenido cubre también
    # respuestas sin chunks (mocks o proveedores sin streaming).
    text = response&.content.to_s
    text = full_text if text.blank?
    raise Error, "La IA respondió vacío" if text.blank?

    # Sanitizar formato markdown no deseado (defensa en profundidad;
    # el system prompt ya lo prohíbe, pero la IA podría no obedecer).
    text = sanitize_markdown(text)

    # Validar que la IA devolvió exactamente 3 opciones antes de guardar.
    options = Message.new(role: "assistant", content: text).trip_options
    raise Error, "La IA no devolvió las 3 opciones esperadas (se encontraron #{options.size})" if options.size != 3

    text
  rescue Timeout::Error
    raise Error, "La IA tardó demasiado en responder (#{IA_TIMEOUT_SECONDS}s). Intenta de nuevo."
  rescue RubyLLM::Error, RubyLLM::ConfigurationError, Faraday::Error => e
    raise Error, e.message
  end

  private

  def provider
    value = ENV.fetch("IA_PROVIDER", "ollama").to_s
    raise Error, "IA_PROVIDER no válido: #{value.inspect}. Usa 'ollama' o 'gemini'." unless %w[ollama gemini].include?(value)

    value
  end

  def model
    if provider == "gemini"
      ENV["GEMINI_MODEL"].presence || ENV["IA_MODEL"].presence || "gemini-3.5-flash-lite"
    else
      ENV["IA_MODEL"].presence || "llama3.2:1b"
    end
  end

  # Reintenta únicamente si el proveedor falló antes de entregar el primer
  # fragmento. Una vez que el cliente ya recibió texto, reintentar duplicaría
  # la respuesta en la burbuja que se está mostrando.
  def stream_response(llm, prompt, &on_chunk)
    attempts = 0

    begin
      full_text = +""
      streamed = false

      response = Timeout.timeout(IA_TIMEOUT_SECONDS) do
        llm.ask(prompt) do |chunk|
          fragment = chunk.content.to_s
          next if fragment.empty?

          streamed = true
          full_text << fragment
          on_chunk&.call(fragment)
        end
      end

      [ response, full_text ]
    rescue *RETRYABLE_ERRORS => e
      raise Error, e.message if streamed || attempts >= MAX_RETRIES

      attempts += 1
      sleep(RETRY_BASE_DELAY * (2 ** (attempts - 1)))
      retry
    end
  end

  def sanitize_markdown(text)
    text
      .gsub(/\*\*(.*?)\*\*/m, '\1')   # **negrita** -> negrita
      .gsub(/\*(.*?)\*/m, '\1')       # *cursiva* -> cursiva
      .gsub(/^#+\s*/m, "")            # # títulos -> sin numeral
      .gsub(/^[-*]\s+/m, "")          # - o * viñetas -> sin viñeta
      .strip
  end
end
