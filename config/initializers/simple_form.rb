# frozen_string_literal: true

# Use this setup block to configure all options available in SimpleForm.
SimpleForm.setup do |config|
  config.wrappers :default, class: "form-group",
                            hint_class: "field-with-hint",
                            error_class: "field-with-errors",
                            valid_class: "field-without-errors" do |b|
    b.use :html5
    b.use :placeholder
    b.optional :maxlength
    b.optional :pattern
    b.optional :min_max
    b.optional :readonly
    b.use :label, class: "form-label"
    b.use :input, class: "form-control"
    b.use :error, wrap_with: { tag: :div, class: "invalid-feedback" }
    b.use :hint, wrap_with: { tag: :p, class: "form-text" }
  end

  config.wrappers :vertical_file_input, tag: :div, class: "form-group", error_class: "is-invalid" do |b|
    b.use :html5
    b.use :label, class: "form-label"
    b.use :input, class: "form-control"
    b.use :error, wrap_with: { tag: :div, class: "invalid-feedback" }
    b.use :hint, wrap_with: { tag: :p, class: "form-text" }
  end

  config.default_wrapper = :default

  config.input_class = "form-control"
  config.label_class = "form-label"
  config.button_class = "btn btn-primary"
  config.error_notification_class = "form-error-summary"
end
