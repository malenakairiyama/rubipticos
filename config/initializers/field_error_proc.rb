# Bootstrap espera input.is-invalid y .invalid-feedback como hermanos; el wrapper
# div.field_with_errors que agrega ActionView rompe ese selector (y también
# .input-group, .form-floating y .form-check). Sin wrapper: cada vista marca
# is-invalid, aria-invalid y aria-describedby a mano.
# Ver D18 en docs/decisiones.md.
ActiveSupport.on_load(:action_view) do
  ActionView::Base.field_error_proc = proc { |html_tag, _instance| html_tag }
end
