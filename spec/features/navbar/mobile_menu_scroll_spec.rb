# frozen_string_literal: true

require 'rails_helper'

feature 'Tramway navbar mobile menu scroll', :js, type: :feature do
  before do
    Capybara.javascript_driver = :headless_chrome_mobile
    visit '/admin/posts'
    page.execute_script(<<~JS)
      const list = document.querySelector('#mobile-menu ul')
      for (let i = 0; i < 40; i++) {
        const item = document.createElement('li')
        item.textContent = `Extra item ${i}`
        item.style.height = '48px'
        list.appendChild(item)
      }
    JS
    find('#mobile-menu-button').click
  end

  after do
    Capybara.javascript_driver = :headless_chrome
  end

  scenario 'scrolls the items when they do not fit on the screen, keeping Close visible' do
    scroller = '#mobile-menu .tramway-navbar__mobile-scroll'
    scrollable = page.evaluate_script(
      "document.querySelector('#{scroller}').scrollHeight > document.querySelector('#{scroller}').clientHeight"
    )
    page.execute_script("document.querySelector('#{scroller}').scrollTop = 500")

    expect(scrollable).to be(true)
    expect(page.evaluate_script("document.querySelector('#{scroller}').scrollTop")).to be > 0
    expect(page).to have_css '#mobile-menu-close-button', visible: :visible
  end
end
