# frozen_string_literal: true

module Tramway
  module Form
    # Date field: the TimeMagic calendar popover (see DatetimePickerComponent)
    class DateFieldComponent < DatetimePickerComponent
      def mode
        :date
      end
    end
  end
end
