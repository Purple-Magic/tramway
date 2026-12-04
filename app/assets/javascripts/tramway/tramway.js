import { Controller } from "@hotwired/stimulus"
/* global console, fetch, setInterval, clearInterval, DOMParser */

class TramwaySelect extends Controller {
  static targets = ["dropdown", "showSelectedArea", "hiddenInput", "caretDown", "caretUp"]

  static values = {
    items: Array,
    dropdownContainer: String,
    itemContainer: String,
    selectedItemTemplate: String,
    dropdownState: String,
    selectedItems: Array,
    placeholder: String,
    selectAsInput: String,
    value: Array,
    onChange: String,
    multiple: Boolean,
    autocomplete: Boolean,
    autocompleteInput: String
  }

  connect() {
    this.dropdownState = 'closed';

    this.items = JSON.parse(this.element.dataset.items).map((item, index) => {
      return {
        index,
        text: item.text == null ? '' : item.text.toString(),
        value: item.value.toString(),
        selected: false
      }
    });

    const initialValues = this.element.dataset.value === undefined ? [] : JSON.parse(this.element.dataset.value);
    const selectedValues = new Set(initialValues.map(value => value.toString()));
    const missingValues = initialValues
      .map(value => value.toString())
      .filter(value => !this.items.some(item => item.value.toString() === value));

    if (missingValues.length > 0) {
      console.warn(
        `Tramway select ignored ${missingValues.length} stale selected value${missingValues.length === 1 ? '' : 's'} ` +
        `that are not present in the collection: ${missingValues.join(', ')}.`
      );
    }

    this.items.forEach(item => {
      item.selected = selectedValues.has(item.value.toString());
    });

    this.selectedItems = this.items.filter(item => item.selected);

    this.renderSelectedItems();
  }

  renderSelectedItems() {
    const allItems = this.fillTemplate(this.element.dataset.selectedItemTemplate, this.selectedItems)

    let content = allItems;

    if (this.autocomplete() && (this.multiple() || this.selectedItems.length === 0)) {
      content += this.element.dataset.autocompleteInput;
    }

    this.showSelectedAreaTarget.innerHTML = content;
    this.showSelectedAreaTarget.insertAdjacentHTML("beforeEnd", this.input());
    this.updateInputOptions();
  }

  fillTemplate(template, items) {
    return items.map((item) => {
      return template.replace(/{{text}}/g, item.text).replace(/{{value}}/g, item.value)
    }).join('')
  }

  closeOnClickOutside(event) {
    if (this.dropdownState === 'open' && !this.element.contains(event.target)) {
      this.closeDropdown();
    }
  }

  toggleDropdown(event) {
    // Clicking into the autocomplete search input bubbles up to this action. While the dropdown
    // is already open, that click should keep it open (so the user can keep typing/selecting)
    // rather than close it on every refocus.
    if (this.dropdownState === 'open' && event && event.target.tagName === 'INPUT') {
      return;
    }

    if (this.dropdownState === 'closed') {
      this.openDropdown();
    } else {
      this.closeDropdown();
    }
  }

  rerenderItems() {
    this.closeDropdown();
    this.openDropdown();
  }

  openDropdown() {
    this.dropdownState = 'open';
    this.dropdownTarget.insertAdjacentHTML("afterend", this.template);

    if (this.dropdown()) {
      this.dropdown().addEventListener('click', event => event.stopPropagation());
    }

    this.caretDownTarget.classList.add('hidden');
    this.caretUpTarget.classList.remove('hidden');

    if (this.autocomplete()) {
      this.searchInput()?.focus();
    }
  }

  searchInput() {
    return this.showSelectedAreaTarget.querySelector('input');
  }

  dropdown() {
    return this.element.querySelector('#dropdown');
  }

  closeDropdown() {
    this.dropdownState = 'closed';

    if (this.dropdown()) {
      this.dropdown().remove();
    }

    const onChange = this.element.dataset.onChange;

    if (onChange) {
      const [controllerName, actionName] = onChange.split('#');
      const controller = this.application.controllers.find(controller => controller.identifier === controllerName)

      if (controller) {
        if (typeof controller[actionName] === 'function') {
          controller[actionName]({ target: this.element });
        } else {
          alert(`Action not found: ${actionName}`); // eslint-disable-line no-undef
        }
      } else {
        alert(`Controller not found: ${controllerName}`); // eslint-disable-line no-undef
      }
    }

    this.caretDownTarget.classList.remove('hidden');
    this.caretUpTarget.classList.add('hidden');
  }

  get template() {
    return this.element.dataset.dropdownContainer.replace(
      /{{content}}/g,
      this.fillTemplate(this.element.dataset.itemContainer, this.items.filter(item => !item.selected))
    );
  }

  toggleItem({ currentTarget }) {
    const itemIndex = this.items.findIndex(x => x.value === currentTarget.dataset.value);
    const itemSelectedIndex = this.selectedItems.findIndex(x => x.value === currentTarget.dataset.value);

    if (itemIndex === -1) {
      return;
    }

    if (!this.multiple()) {
      this.selectedItems = [];
      this.items.forEach(item => item.selected = false);
      this.closeDropdown()
    }

    if (itemSelectedIndex !== -1) {
      this.selectedItems = this.selectedItems.filter((_, index) => index !== itemSelectedIndex);
      this.items[itemIndex].selected = false;
    } else {
      this.selectedItems.push(this.items[itemIndex]);
      this.items[itemIndex].selected = true;
    }

    this.renderSelectedItems();

    if (this.multiple()) {
      this.rerenderItems();
    }
  }

  input() {
    const placeholder = this.selectedItems.length > 0 ? '' : this.element.dataset.placeholder;
    return this.element.dataset.selectAsInput.replace(/{{placeholder}}/g, placeholder);
  }

  updateInputOptions() {
    this.hiddenInputTarget.innerHTML = '';
    this.selectedItems.forEach(selected => {
      const option = document.createElement("option");
      option.text = selected.text;
      option.value = selected.value;
      option.setAttribute("selected", true);
      this.hiddenInputTarget.append(option);
    });

    this.hiddenInputTarget.value = this.selectedItems.map(item => item.value);
  }

  multiple() {
    return this.element.dataset.multiple == 'true';
  }

  autocomplete() {
    return this.element.dataset.autocomplete == 'true';
  }

  search(event) {
    const searchTerm = event.target.value.toLowerCase();
    const filteredItems = this.items.filter(item => item.text.toLowerCase().includes(searchTerm) && !item.selected);
    const dropdown = this.dropdown();

    if (dropdown) {
      dropdown.innerHTML = this.fillTemplate(this.element.dataset.itemContainer, filteredItems);
    }
  }
}

class UiCheckbox extends Controller {
  static targets = ["input", "button", "indicator"]

  connect() {
    this.sync()
  }

  toggle(event) {
    event.preventDefault()

    if (this.inputTarget.disabled) return

    this.inputTarget.click()
    this.sync()
  }

  // Visuals come from CSS (`.tramway-form__check-input[data-state]`); this only syncs state and ARIA.
  sync() {
    const checked = this.inputTarget.checked
    const state = checked ? "checked" : "unchecked"

    this.buttonTarget.setAttribute("aria-checked", checked.toString())
    this.buttonTarget.dataset.state = state
    this.indicatorTarget.toggleAttribute("hidden", !checked)
    this.buttonTarget.toggleAttribute("disabled", this.inputTarget.disabled)
  }
}

class Tooltip extends Controller {
  static targets = ["panel"]

  toggle(event) {
    event.stopPropagation()

    this.panelTarget.classList.toggle("hidden")
  }

  closeOnClickOutside(event) {
    if (this.element.contains(event.target)) return

    this.panelTarget.classList.add("hidden")
  }
}

class Navbar extends Controller {
  connect() {
    this.root = document.documentElement
    this.desktopBreakpoint = 768
    this.menuHiddenClass = 'hidden'
    this.menuOffscreenClass = '-translate-x-full'
    this.rootLockClass = 'overflow-hidden'
    this.desktopNavbarExpandedWidthClass = 'md:w-72'
    this.desktopNavbarCollapsedWidthClass = 'md:w-24'
    this.desktopMainExpandedPaddingClass = 'md:pl-72'
    this.desktopMainCollapsedPaddingClass = 'md:pl-24'
    this.hiddenInteractionClasses = ['opacity-0', 'pointer-events-none']
    this.expandedStorageKey = 'tramway-navbar-expanded'

    this.desktopNavbar = this.element
    this.desktopHeader = document.getElementById('desktop-navbar-header')
    this.desktopMenu = document.getElementById('desktop-navbar-content')
    this.desktopMainContainer = document.getElementById('tramway-main-container')
    this.desktopToggleButton = document.getElementById('desktop-navbar-toggle-button')
    this.desktopToggleIcon = document.getElementById('desktop-navbar-toggle-icon')
    this.desktopToggleWrapper = document.getElementById('desktop-navbar-toggle-wrapper')
    this.mobileButton = document.getElementById('mobile-menu-button')
    this.mobileCloseButton = document.getElementById('mobile-menu-close-button')
    this.mobileMenu = document.getElementById('mobile-menu')

    this.handleMobileToggle = this.toggleMobileMenu.bind(this)
    this.handleMobileClose = this.closeMobileMenu.bind(this)
    this.handleBeforeCache = this.handleBeforeCache.bind(this)
    this.handleResize = this.handleResize.bind(this)
    this.handleDesktopToggle = this.toggleDesktopExpanded.bind(this)

    this.bindMobileControls()
    this.bindDesktopControls()
    document.addEventListener('turbo:before-cache', this.handleBeforeCache)
    window.addEventListener('resize', this.handleResize)

    this.syncDesktopExpandedState()
    this.setupCollapsedTooltips()
  }

  // Collapsed sidebar: a single fixed bubble shows the label of the hovered/focused icon (like TimeMagic).
  setupCollapsedTooltips() {
    if (!this.isVertical() || !this.desktopMenu) return

    this.tooltipBubble = document.createElement('div')
    this.tooltipBubble.className = 'tramway-tooltip-bubble'
    this.tooltipBubble.setAttribute('role', 'tooltip')
    this.element.appendChild(this.tooltipBubble)

    this.showTooltip = (event) => {
      const item = event.target.closest('.tramway-nav-item')
      const collapsed = this.root.getAttribute('data-tramway-navbar-expanded') === 'false'
      if (!item || !collapsed || !item.title) return

      const rect = item.getBoundingClientRect()
      this.tooltipBubble.textContent = item.title
      this.tooltipBubble.style.left = `${rect.right + 8}px`
      this.tooltipBubble.style.top = `${rect.top + rect.height / 2}px`
      this.tooltipBubble.dataset.visible = 'true'
    }
    this.hideTooltip = () => { this.tooltipBubble.dataset.visible = 'false' }

    this.desktopMenu.addEventListener('mouseover', this.showTooltip)
    this.desktopMenu.addEventListener('focusin', this.showTooltip)
    this.desktopMenu.addEventListener('mouseout', this.hideTooltip)
    this.desktopMenu.addEventListener('focusout', this.hideTooltip)
  }

  readStoredExpanded() {
    try {
      return window.localStorage.getItem(this.expandedStorageKey)
    } catch {
      return null
    }
  }

  writeStoredExpanded(expanded) {
    try {
      window.localStorage.setItem(this.expandedStorageKey, expanded ? 'true' : 'false')
    } catch {
      /* localStorage unavailable (e.g. private mode) — state simply won't persist */
    }
  }

  disconnect() {
    if (this.tooltipBubble) this.tooltipBubble.remove()
    document.removeEventListener('turbo:before-cache', this.handleBeforeCache)
    window.removeEventListener('resize', this.handleResize)
  }

  bindMobileControls() {
    if (this.mobileButton) {
      this.mobileButton.addEventListener('click', this.handleMobileToggle)
    }

    if (this.mobileCloseButton) {
      this.mobileCloseButton.addEventListener('click', this.handleMobileClose)
    }

    if (this.mobileMenu) {
      this.mobileMenu.querySelectorAll('a').forEach((link) => {
        link.addEventListener('click', () => this.closeMobileMenu())
      })
    }
  }

  bindDesktopControls() {
    if (this.isVertical() && this.desktopToggleButton) {
      this.desktopToggleButton.addEventListener('click', this.handleDesktopToggle)
    }
  }

  handleBeforeCache() {
    this.closeMobileMenu({ hideImmediately: true })
  }

  handleResize() {
    if (window.innerWidth >= 640) {
      this.closeMobileMenu({ hideImmediately: true })
    }

    if (this.isDesktopViewport()) {
      this.syncDesktopExpandedState()
    }
  }

  toggleMobileMenu() {
    if (!this.mobileMenu) return

    if (this.mobileMenu.classList.contains(this.menuHiddenClass)) {
      this.openMobileMenu()
      return
    }

    this.closeMobileMenu()
  }

  openMobileMenu() {
    if (!this.mobileMenu) return

    this.mobileMenu.classList.remove(this.menuHiddenClass)
    window.requestAnimationFrame(() => {
      this.mobileMenu.classList.remove(this.menuOffscreenClass)
      this.root.classList.add(this.rootLockClass)
    })
  }

  closeMobileMenu({ hideImmediately = false } = {}) {
    if (!this.mobileMenu) {
      this.root.classList.remove(this.rootLockClass)
      return
    }

    this.mobileMenu.classList.add(this.menuOffscreenClass)
    this.root.classList.remove(this.rootLockClass)

    if (hideImmediately) {
      this.mobileMenu.classList.add(this.menuHiddenClass)
      return
    }

    this.mobileMenu.addEventListener(
      'transitionend',
      () => this.mobileMenu.classList.add(this.menuHiddenClass),
      { once: true }
    )
  }

  toggleDesktopExpanded() {
    this.setDesktopExpanded(this.desktopNavbar.dataset.expanded === 'false', { persist: true })
  }

  syncDesktopExpandedState() {
    const storedExpanded = this.readStoredExpanded()
    const expanded = storedExpanded === null ? this.desktopNavbar.dataset.expanded !== 'false' : storedExpanded !== 'false'

    this.setDesktopExpanded(expanded)
  }

  setDesktopExpanded(expanded, { persist = false } = {}) {
    if (!this.isVertical() || !this.desktopNavbar || !this.desktopHeader || !this.desktopMenu || !this.desktopMainContainer || !this.desktopToggleButton || !this.desktopToggleWrapper) {
      return
    }

    if (persist) {
      this.writeStoredExpanded(expanded)
    }

    if (expanded) {
      document.documentElement.removeAttribute('data-tramway-navbar-expanded')
    } else {
      document.documentElement.setAttribute('data-tramway-navbar-expanded', 'false')
    }

    this.desktopNavbar.classList.toggle(this.desktopNavbarExpandedWidthClass, expanded)
    this.desktopNavbar.classList.toggle(this.desktopNavbarCollapsedWidthClass, !expanded)
    this.desktopNavbar.dataset.expanded = expanded ? 'true' : 'false'

    this.desktopMainContainer.classList.toggle(this.desktopMainExpandedPaddingClass, expanded)
    this.desktopMainContainer.classList.toggle(this.desktopMainCollapsedPaddingClass, !expanded)

    this.hiddenInteractionClasses.forEach((className) => {
      this.desktopHeader.classList.toggle(className, !expanded)
    })

    this.desktopHeader.toggleAttribute('inert', !expanded)
    this.desktopHeader.setAttribute('aria-hidden', expanded ? 'false' : 'true')

    this.desktopToggleWrapper.classList.toggle('justify-end', expanded)
    this.desktopToggleWrapper.classList.toggle('justify-center', !expanded)
    if (this.desktopToggleIcon) {
      this.desktopToggleIcon.classList.toggle('rotate-180', !expanded)
    }

    this.desktopToggleButton.setAttribute('aria-label', expanded ? 'Collapse sidebar' : 'Expand sidebar')

    this.desktopToggleButton.setAttribute('aria-expanded', expanded ? 'true' : 'false')
  }

  isVertical() {
    return this.element.dataset.direction === 'vertical'
  }

  isDesktopViewport() {
    return this.isVertical() && window.innerWidth >= this.desktopBreakpoint
  }
}

class Collapsible extends Controller {
  static targets = ["panel", "icon", "toggle"]

  connect() {
    this.expanded = true

    const stored = this.readStored()
    const expanded = stored === null ? true : stored === 'true'

    this.setExpanded(expanded, { animate: false })
  }

  toggle(event) {
    event.preventDefault()

    this.setExpanded(!this.expanded, { persist: true })
  }

  setExpanded(expanded, { persist = false, animate = true } = {}) {
    this.expanded = expanded

    if (animate) {
      this.animateTo(expanded)
    } else {
      this.panelTarget.style.height = expanded ? 'auto' : '0px'
      this.panelTarget.style.opacity = expanded ? '1' : '0'
    }

    const expandedCarrier = this.hasToggleTarget ? this.toggleTarget : this.element
    expandedCarrier.setAttribute('aria-expanded', expanded ? 'true' : 'false')

    if (this.hasIconTarget) {
      this.iconTarget.classList.toggle('rotate-180', !expanded)
    }

    if (persist) {
      this.writeStored(expanded)
    }
  }

  // Animates between the panel's current rendered height and its target height, rather than
  // to/from `auto` directly (which cannot be transitioned). `height` is one of the few
  // properties animate.md tolerates outside transform/opacity, since an accordion has no
  // transform equivalent.
  animateTo(expanded) {
    const panel = this.panelTarget
    const targetHeight = expanded ? panel.scrollHeight : 0

    panel.style.height = `${panel.getBoundingClientRect().height}px`
    panel.getBoundingClientRect() // force reflow so the browser registers the start value

    requestAnimationFrame(() => {
      panel.style.height = `${targetHeight}px`
      panel.style.opacity = expanded ? '1' : '0'
    })

    panel.addEventListener('transitionend', () => {
      if (this.expanded) panel.style.height = 'auto'
    }, { once: true })
  }

  readStored() {
    try {
      return window.localStorage.getItem(this.storageKey)
    } catch {
      return null
    }
  }

  writeStored(expanded) {
    try {
      window.localStorage.setItem(this.storageKey, expanded ? 'true' : 'false')
    } catch {
      /* localStorage unavailable (e.g. private mode) — state simply won't persist */
    }
  }

  get storageKey() {
    return `tramway-collapsible-${this.element.dataset.key || 'default'}`
  }
}

// Periodically re-fetches the current page and swaps the innerHTML of each marked
// "refreshable" target by id, so pages reflect background changes (e.g. job status moving
// through SolidQueue) without a full reload. A target is skipped while it has a checked
// checkbox or focus inside it, so an in-progress bulk selection or form entry isn't clobbered.
class AutoRefresh extends Controller {
  static targets = ["refreshable"]

  static values = {
    interval: { type: Number, default: 4000 }
  }

  static STORAGE_KEY = 'tramway-auto-refresh'

  connect() {
    this.refreshing = false
    if (this.enabled()) this.start()
    this.syncToggles()
  }

  start() {
    this.stop()
    this.timer = setInterval(() => this.refresh(), this.intervalValue)
  }

  stop() {
    clearInterval(this.timer)
  }

  // Bound to an optional checkbox (`data-action="change->tramway--auto-refresh#toggle"`); the choice is remembered.
  toggle(event) {
    try {
      window.localStorage.setItem(AutoRefresh.STORAGE_KEY, event.target.checked ? 'on' : 'off')
    } catch {
      // storage unavailable: the choice just isn't remembered
    }

    event.target.checked ? this.start() : this.stop()
  }

  enabled() {
    try {
      return window.localStorage.getItem(AutoRefresh.STORAGE_KEY) !== 'off'
    } catch {
      return true
    }
  }

  syncToggles() {
    this.element.querySelectorAll('[data-tramway-auto-refresh-toggle]').forEach((box) => { box.checked = this.enabled() })
  }

  disconnect() {
    this.stop()
  }

  async refresh() {
    if (this.refreshing || document.hidden) return

    this.refreshing = true

    try {
      const response = await fetch(window.location.href, { headers: { 'X-Requested-With': 'XMLHttpRequest' } })

      if (!response.ok) return

      const next = new DOMParser().parseFromString(await response.text(), 'text/html')

      this.refreshableTargets.forEach((target) => this.updateTarget(target, next))
    } finally {
      this.refreshing = false
    }
  }

  updateTarget(target, next) {
    if (!target.id || this.hasPendingInput(target)) return

    const replacement = next.getElementById(target.id)

    if (replacement) {
      target.innerHTML = replacement.innerHTML
    }
  }

  hasPendingInput(target) {
    const focused = target.contains(document.activeElement) &&
      document.activeElement.matches('input, textarea, select')

    return target.querySelector('input:checked') !== null || focused
  }
}

export { TramwaySelect, UiCheckbox, Tooltip, Navbar, Collapsible, AutoRefresh }
