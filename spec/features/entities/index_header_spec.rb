# frozen_string_literal: true

require 'rails_helper'

feature 'Entities index header', :js, type: :feature do
  scenario 'keeps the New button on the opposite side of the title' do
    page.driver.browser.manage.window.resize_to(1400, 900) if page.driver.respond_to?(:browser)
    visit '/admin/posts'

    rects = page.evaluate_script(<<~JS)
      (() => {
        const t = document.querySelector('.tramway-page-header__top h1').getBoundingClientRect();
        const a = document.querySelector('.tramway-page-header__top .tramway-actions').getBoundingClientRect();
        const h = document.querySelector('.tramway-page-header__top');
        return { titleRight: t.right, actionsLeft: a.left, actionsTop: a.top, titleTop: t.top, display: getComputedStyle(h).display, cls: h.outerHTML.slice(0, 400) };
      })()
    JS
    expect(rects['actionsLeft']).to be > rects['titleRight']
    expect((rects['actionsTop'] - rects['titleTop']).abs).to be < 40
  end
end
