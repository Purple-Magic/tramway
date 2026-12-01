# frozen_string_literal: true

require 'rails_helper'

feature 'Date and datetime pickers', :js, type: :feature do
  before { visit new_user_path }

  scenario 'shows the placeholder and opens the calendar popover from the trigger' do
    trigger = find('#user_birthday_popover', visible: :all).find(:xpath, '..').find('.tramway-datetimepicker__trigger')

    expect(trigger).to have_text 'Select date'
    trigger.click

    expect(page).to have_css '#user_birthday_popover:popover-open'
    expect(page).to have_css '#user_birthday_popover .tramway-datetimepicker__day', minimum: 28
  end

  scenario 'picking a day writes the date into the hidden field and closes the popover' do
    find('#user_birthday_popover', visible: :all).find(:xpath, '..').find('.tramway-datetimepicker__trigger').click
    find('#user_birthday_popover .tramway-datetimepicker__day', text: /\A15\z/).click

    expect(find('#user_birthday', visible: :all, match: :first).value).to match(/\A\d{4}-\d{2}-15\z/)
    expect(page).not_to have_css '#user_birthday_popover:popover-open'
  end

  scenario 'datetime mode has hour and minute selects and writes the time' do
    find('#user_joined_at_popover', visible: :all).find(:xpath, '..').find('.tramway-datetimepicker__trigger').click
    find('#user_joined_at_popover .tramway-datetimepicker__day', text: /\A10\z/).click
    find('#user_joined_at_popover select[data-tramway-datetime-picker-target="hour"]').select('09')
    find('#user_joined_at_popover select[data-tramway-datetime-picker-target="minute"]').select('30')

    expect(find('#user_joined_at', visible: :all).value).to match(/\A\d{4}-\d{2}-10T09:30\z/)
  end

  scenario 'renders the TimeMagic row layout with the label icon' do
    expect(page).to have_css '.tramway-form__field > .tramway-form__field-label .tramway-form__label-icon'
    expect(page).to have_css '.tramway-form__field > .tramway-form__control'
    expect(page).to have_css '.tramway-form', count: 1
  end

  scenario 'styles a plain check_box_tag inside the form card like the Tramway checkbox' do
    style = page.evaluate_script(<<~JS)
      (() => {
        const box = document.getElementById('legacy_flag');
        const css = getComputedStyle(box);
        return { appearance: css.appearance, width: css.width, background: css.backgroundColor };
      })()
    JS

    expect(style['appearance']).to eq 'none'
    expect(style['width']).to eq '18px'
    expect(style['background']).not_to eq 'rgba(0, 0, 0, 0)'
  end

  scenario 'shows a pointer cursor on a checkbox and on the label right after it' do
    cursors = page.evaluate_script(<<~JS)
      (() => {
        const box = document.getElementById('legacy_flag');
        const label = document.createElement('label');
        label.textContent = 'text';
        box.after(label);
        return [getComputedStyle(box).cursor, getComputedStyle(label).cursor];
      })()
    JS

    expect(cursors).to eq %w[pointer pointer]
  end
end
