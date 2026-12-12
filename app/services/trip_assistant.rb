class TripAssistant
  class Error < StandardError; end

  MAX_RETRIES = 3
  RETRY_BASE_DELAY = 1 # segundo
  LLM_TIMEOUT = 30 # segundos

  def provider
    ENV.fetch("IA_PROVIDER", "ollama")
  end

  def model
    ENV.fetch("IA_MODEL", provider == "gemini" ? "gemini-3.5-flash-lite" : "llama3.2:1b")
  end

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

  def reply
    messages = @chat.messages.order(:created_at, :id).to_a
    last = messages.pop
    raise Error, "No hay un mensaje del usuario que responder" unless last&.role == "user"

    llm = RubyLLM.chat(model: model, provider: provider, assume_model_exists: provider == "ollama")
    llm.with_instructions(SYSTEM_PROMPT)

    # Conversación previa, para que la IA recuerde lo que ya se habló.
    messages.each { |message| llm.add_message(role: message.role.to_sym, content: message.content) }

    text = with_retries do
      Timeout.timeout(LLM_TIMEOUT) do
        llm.ask(last.content).content.to_s
      end
    end
    raise Error, "La IA respondió vacío" if text.blank?

    # Sanitizar formato markdown no deseado (defensa en profundidad;
    # el system prompt ya lo prohíbe, pero la IA podría no obedecer).
    text = sanitize_markdown(text)

    # Validar que la IA devolvió exactamente 3 opciones antes de guardar.
    options = Message.new(role: "assistant", content: text).trip_options
    raise Error, "La IA no devolvió las 3 opciones esperadas (se encontraron #{options.size})" if options.size != 3

    text
  rescue RubyLLM::Error, RubyLLM::ConfigurationError, Faraday::Error => e
    raise Error, e.message
  end

  private

  def with_retries
    retries = 0
    begin
      yield
    rescue RubyLLM::Error, RubyLLM::ConfigurationError, Faraday::Error, Timeout::Error => e
      retries += 1
      if retries <= MAX_RETRIES
        sleep(calculate_delay(retries))
        retry
      end
      raise Error, e.message
    end
  end

  def calculate_delay(retry_number)
    RETRY_BASE_DELAY * (2 ** (retry_number - 1))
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
