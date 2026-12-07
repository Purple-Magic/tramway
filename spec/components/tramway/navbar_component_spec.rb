# frozen_string_literal: true

require 'rails_helper'

describe Tramway::NavbarComponent, type: :component do
  context 'with title checks' do
    it 'renders title' do
      render_inline(described_class.new(title: 'Purple Magic'))

      expect(page).to have_text 'Purple Magic'
    end
  end

  context 'with version display' do
    it 'shows the Tramway version by default' do
      render_inline(described_class.new(title: 'Purple Magic'))

      expect(page).to have_css '.tramway-navbar-version', text: "v#{Tramway::VERSION}"
    end

    it 'hides the version with show_version: false' do
      render_inline(described_class.new(title: 'Purple Magic', show_version: false))

      expect(page).not_to have_text "v#{Tramway::VERSION}"
    end
  end

  context 'with a long mobile menu' do
    it 'makes the item list scrollable above the pinned Close button' do
      render_inline(described_class.new(title: 'Purple Magic'))

      expect(page).to have_css '#mobile-menu .tramway-navbar__mobile-scroll.overflow-y-auto.min-h-0'
      expect(page).to have_css '#mobile-menu.h-dvh'
    end
  end

  context 'with mobile controls' do
    it 'renders a bottom close button for mobile menu' do
      render_inline(described_class.new(title: 'Purple Magic'))

      expect(page).to have_button 'Close'
      expect(page).not_to have_css '#mobile-menu-close-button', text: '⨯'
    end
  end

  context 'with desktop direction controls' do
    it 'defaults to the expanded vertical desktop layout' do
      render_inline(described_class.new(title: 'Purple Magic', left_items: ["<a href='/test'>Test</a>".html_safe]))

      desktop_navbar_css = [
        '#desktop-navbar.tramway-navbar.tramway-navbar--bar.flex.flex-col.px-4.py-3.sm\\:px-6',
        '#desktop-navbar.md\\:fixed.md\\:left-0.md\\:top-0.md\\:z-40.md\\:w-72',
        '[data-expanded="true"]'
      ].join

      expect(page).to have_css desktop_navbar_css
      expect(page).to have_css '#desktop-navbar-header'
      expect(page).to have_css '#desktop-navbar-content'
      expect(page).to have_css '#desktop-navbar-toggle-button[aria-label="Collapse sidebar"]'
      expect(page).to have_css '.tramway-navbar-desktop-vertical'
    end

    it 'renders the mobile toggle on vertical navigation too' do
      render_inline(described_class.new(title: 'Purple Magic', left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css '#mobile-menu-button'
    end

    it 'renders the vertical items list inside the padded nav area' do
      render_inline(described_class.new(title: 'Purple Magic', left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css '#desktop-navbar-content ul.tramway-navbar-desktop-vertical-list'
    end

    it 'uses a left chevron icon when expanded' do
      render_inline(described_class.new(title: 'Purple Magic', left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css '#desktop-navbar-toggle-icon.fa.fa-chevron-left'
    end

    it 'renders the horizontal desktop root contract' do
      render_inline(
        described_class.new(
          title: 'Purple Magic',
          direction: :horizontal,
          left_items: ["<a href='/test'>Test</a>".html_safe]
        )
      )

      expect(page).to have_css '#desktop-navbar[data-direction="horizontal"]'
    end

    it 'renders separate left and right desktop groups when horizontal is requested' do
      render_inline(
        described_class.new(
          title: 'Purple Magic',
          direction: :horizontal,
          left_items: ["<a href='/test'>Test</a>".html_safe]
        )
      )

      expect(page).to have_css '#desktop-navbar > .flex > ul.hidden.md\\:flex.items-center.space-x-4:first-of-type'
      expect(page).to have_css '#desktop-navbar > .flex > ul.hidden.md\\:flex.items-center.space-x-4:last-of-type'
    end

    it 'keeps the mobile menu button available in horizontal mode' do
      render_inline(
        described_class.new(
          title: 'Purple Magic',
          direction: :horizontal,
          left_items: ["<a href='/test'>Test</a>".html_safe]
        )
      )

      expect(page).not_to have_css '#desktop-navbar-content'
      expect(page).not_to have_css '#desktop-navbar-toggle-button'
      expect(page).to have_css '#mobile-menu-button'
    end
  end

  context 'with mobile nav items' do
    it 'uses larger touch targets for nav items' do
      render_inline(described_class.new(left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css('#mobile-menu a[href="/test"]', text: 'Test')
    end
  end

  context 'with items checks' do
    it 'renders left items' do
      render_inline(described_class.new(left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css 'nav'
    end

    it 'renders right items' do
      render_inline(described_class.new(right_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css 'nav'
    end

    it 'renders left and right items' do
      links = ["<a href='/test'>Test</a>".html_safe]

      render_inline(described_class.new(right_items: links, left_items: links))

      expect(page).to have_css 'nav'
    end
  end
end
