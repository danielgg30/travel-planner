require "simple_form"

SimpleForm.setup do |config|
  config.wrappers :default, class: :input_group, hint_class: :field_with_hint, error_class: :is_invalid do |b|
    b.use :html5
    b.use :placeholder
    b.optional :maxlength
    b.optional :pattern
    b.optional :min_max
    b.optional :readonly
    b.use :label, class: "form-label"
    b.use :input, class: "form-control"
    b.use :error, wrap_with: { tag: :div, class: "invalid-feedback" }
    b.use :hint, wrap_with: { tag: :div, class: "form-text" }
  end

  config.wrappers :boolean, tag: :div, class: "form-check", error_class: :is_invalid do |b|
    b.use :html5
    b.optional :readonly
    b.use :label, class: "form-check-label"
    b.use :input, class: "form-check-input"
    b.use :error, wrap_with: { tag: :div, class: "invalid-feedback" }
    b.use :hint, wrap_with: { tag: :div, class: "form-text" }
  end

  config.default_wrapper = :default
  config.button_class = "btn btn-primary"
  config.label_class = "form-label"
  config.input_class = "form-control"
  config.error_notification_tag = :div
  config.error_notification_class = "alert alert-danger"
  config.browser_validations = false
end
