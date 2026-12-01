# frozen_string_literal: true

module Tramway
  module Form
    # Date/time picker, exactly like the TimeMagic one: a hidden form field driven by a popover calendar (and, in
    # `:datetime` mode, an inline hour/minute picker), built on the native Popover API. The `tramway-datetime-picker`
    # Stimulus controller (`DatetimePicker` in `@tramway/tramway`) renders the calendar. `date_field` renders it in
    # `:date` mode and `datetime_field` in `:datetime` mode.
    class DatetimePickerComponent < TailwindComponent
      MODES = %i[date datetime].freeze
      DEFAULT_STEP = 5

      option :mode, default: -> { :date }

      def datetime_mode?
        mode.to_sym == :datetime
      end

      def step
        options.fetch(:step, DEFAULT_STEP)
      end

      def hidden_options
        options.except(:step, :class, :onclick, :placeholder, :horizontal, :label, :include_seconds).merge(
          id: @for,
          value: initial_value,
          data: (options[:data] || {}).merge(tramway_datetime_picker_target: 'input')
        )
      end

      def initial_value
        parsed_value&.strftime(datetime_mode? ? '%Y-%m-%dT%H:%M' : '%Y-%m-%d').to_s
      end

      def initial_display
        time = parsed_value
        return '' unless time

        time.strftime(datetime_mode? ? '%b %-d, %Y, %H:%M' : '%b %-d, %Y')
      end

      def placeholder
        options[:placeholder] || t(datetime_mode? ? 'tramway.pickers.select_date_time' : 'tramway.pickers.select_date')
      end

      def popover_id
        "#{@for}_popover"
      end

      private

      def parsed_value
        return if @value.blank?
        return @value.to_time if @value.respond_to?(:strftime)

        Time.zone.parse(@value.to_s)
      rescue ArgumentError
        nil
      end
    end
  end
end
