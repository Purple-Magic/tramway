# frozen_string_literal: true

module Tramway
  module Form
    # Checkbox field, exactly like the TimeMagic one: a native input (`appearance: none`) with the accent fill and a
    # white check, sharing one <label> with its text. Pass `check_label:` to show a separate caption in the label
    # column; otherwise `label:` is the text next to the box.
    class CheckboxComponent < TailwindComponent
      def container_classes
        return 'tramway-form__field tramway-form__field--horizontal' if options[:horizontal]

        'tramway-form__field'
      end

      def inline_label
        options[:check_label].presence || @label
      end

      def checked?
        !!ActiveModel::Type::Boolean.new.cast(options.fetch(:checked, value))
      end

      def checkbox_options
        options.except(:check_label, :horizontal, :label).merge(id: @for, class: checkbox_classes, checked: checked?)
      end
    end
  end
end
