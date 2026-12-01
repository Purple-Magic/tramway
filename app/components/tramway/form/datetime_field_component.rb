# frozen_string_literal: true

module Tramway
  module Form
    # Date and time field: the TimeMagic calendar and hour/minute popover (see DatetimePickerComponent)
    class DatetimeFieldComponent < DatetimePickerComponent
      def mode
        :datetime
      end
    end
  end
end
