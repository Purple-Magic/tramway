import { Application } from "@hotwired/stimulus"
import { Navbar, TramwaySelect, UiCheckbox, Tooltip, Collapsible, AutoRefresh, DatetimePicker } from "@tramway/tramway"
import { UserForm } from "./user_form_controller"

const application = Application.start()

application.debug = false
window.Stimulus   = application
application.register('tramway-navbar', Navbar)
application.register('tramway-select', TramwaySelect)
application.register('ui--checkbox', UiCheckbox)
application.register('tramway-tooltip', Tooltip)
application.register('tramway--collapsible', Collapsible)
application.register('tramway-datetime-picker', DatetimePicker)
application.register('tramway--auto-refresh', AutoRefresh)
application.register('user-form', UserForm)

export { application }
