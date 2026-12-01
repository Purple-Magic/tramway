# frozen_string_literal: true

require 'rails_helper'
require 'support/view_helpers'

EXPECTED_FORM_CLASSES = {
  label: %w[tramway-form__label],
  text_input: %w[tramway-form__input],
  select_input: %w[tramway-form__select],
  file_button: %w[tramway-form__file-button],
  submit_button: %w[tramway-button tramway-button--submit],
  checkbox_input: %w[tramway-form__check-input]
}.freeze

RICH_TEXT_AREA_CLASSES = Tramway::Form::RichTextAreaComponent::RICH_TEXT_AREA_CLASSES

module DefaultRichTextAreaFormBuilder
  def rich_textarea(attribute, options = {}, &)
    template.content_tag('trix-editor', '', options.merge(input: attribute), &)
  end

  alias rich_text_area rich_textarea
end

Tramway::Views::FormBuilder.prepend(DefaultRichTextAreaFormBuilder)

describe Tramway::Form::Builder, type: :view do
  let(:resource) { build :user }
  let(:form_options) { {} }
  let(:builder) { described_class.new :user, resource, view, form_options }

  shared_examples 'form label and text input classes' do |expected_classes|
    it 'gets default value' do
      expect(output).to have_selector "label.#{class_selector(expected_classes.fetch(:label))}"
      expect(output).to have_selector "input.#{class_selector(expected_classes.fetch(:text_input))}"
    end
  end

  shared_examples 'form label and text input type classes' do |expected_classes|
    it 'renders input with tailwind classes' do
      expect(output).to have_selector "label.#{class_selector(expected_classes.fetch(:label))}"
      expect(output).to have_selector(
        "input[type=\"#{expected_classes.fetch(:type)}\"]." \
        "#{class_selector(expected_classes.fetch(:input))}"
      )
    end
  end

  shared_examples 'file field classes' do |expected_classes|
    it 'renders file label classes' do
      expect(output).to have_selector "label.#{class_selector(expected_classes)}"
    end
  end

  shared_examples 'submit button classes' do |expected_classes|
    it 'renders submit button classes' do
      expect(output).to have_selector "button.#{class_selector(expected_classes)}"
    end
  end

  shared_examples 'select field classes' do |expected_classes|
    it 'has the label' do
      expect(output).to have_selector "label.#{class_selector(expected_classes.fetch(:label))}"
    end

    it 'has the select' do
      expect(output).to have_selector "select.#{class_selector(expected_classes.fetch(:select))}"
      expect(output).to have_selector 'option[value="admin"]'
      expect(output).to have_selector 'option[value="user"]'
    end
  end

  shared_examples 'checkbox field classes' do |expected_classes|
    it 'renders a native checkbox inside the shared check label, followed by its text' do
      expect(output).to have_selector 'label.tramway-form__check input[type="checkbox"].tramway-form__check-input'
      expect(output).to have_selector 'label.tramway-form__check > span.tramway-form__check-label', text: 'Permissions'
    end

    it 'renders the hidden unchecked value' do
      expect(output).to have_selector 'input[type="hidden"]', visible: false
    end

    it 'does not use inline styles or the old button markup' do
      checkbox = Capybara.string(output).find('input[type="checkbox"]')

      expect(checkbox[:style]).to be_nil
      expect(output).not_to have_selector 'button[role="checkbox"]'
    end

    it 'styles the checkbox with the primitive classes' do
      checkbox = Capybara.string(output).find('input[type="checkbox"]')

      expect(checkbox[:class].split).to include(*expected_classes.fetch(:checkbox_input))
    end
  end

  describe '#text_field' do
    context 'with default behaviour' do
      let(:output) { builder.text_field :email }

      context 'with the default classes' do
        it_behaves_like 'form label and text input classes', EXPECTED_FORM_CLASSES
      end
    end

    context 'with small size' do
      let(:form_options) { { size: :small } }
      let(:output) { builder.text_field :email }

      it 'applies small spacing' do
        expect(output).to have_selector 'input.tramway-form__input.tramway-form__input--sm'
      end
    end

    context 'with large size' do
      let(:form_options) { { size: :large } }
      let(:output) { builder.text_field :email }

      it 'applies large spacing' do
        expect(output).to have_selector 'input.tramway-form__input.tramway-form__input--lg'
      end
    end

    context 'when size option is passed directly to the field' do
      let(:output) { builder.text_field :email, size: :large }

      it 'keeps the form size classes' do
        expect(output).to have_selector 'input.tramway-form__input'
      end

      it 'does not render a size attribute' do
        expect(output).not_to have_selector 'input[size]'
      end
    end

    context 'with value from options' do
      let(:value) { 'leopold@purple-magic.com' }
      let(:output) { builder.text_field :email, value: }

      it 'gets value from options' do
        expect(output).to have_selector "input[value='#{value}']"
      end
    end

    context 'with value from object' do
      before { resource.email = email }

      let(:email) { 'leopold@purple-magic.com' }
      let(:output) { builder.text_field :email }

      it 'gets value from object' do
        expect(output).to have_selector "input[value='#{email}']"
      end
    end

    context 'with hint' do
      let(:output) { builder.text_field :email, hint: 'Use your work email address.' }

      it 'renders hint text below the input' do
        expect(output).to have_selector 'input + p.tramway-form__hint', text: 'Use your work email address.'
      end

      it 'does not forward hint as an input attribute' do
        expect(output).not_to have_selector 'input[hint]'
      end
    end
  end

  describe '#email_field' do
    let(:output) { builder.email_field :email }

    context 'with the default classes' do
      it_behaves_like 'form label and text input type classes',
                      label: EXPECTED_FORM_CLASSES[:label],
                      type: 'email',
                      input: EXPECTED_FORM_CLASSES[:text_input]
    end
  end

  describe '#number_field' do
    let(:output) { builder.number_field :id }

    context 'with the default classes' do
      it_behaves_like 'form label and text input type classes',
                      label: EXPECTED_FORM_CLASSES[:label],
                      type: 'number',
                      input: EXPECTED_FORM_CLASSES[:text_input]
    end
  end

  describe '#date_field' do
    let(:output) { builder.date_field :remember_created_at }

    it 'renders the TimeMagic calendar popover instead of the native date input' do
      expect(output).to have_selector '.tramway-datetimepicker[data-controller="tramway-datetime-picker"]'
      expect(output).to have_selector 'button.tramway-datetimepicker__trigger.tramway-form__input'
      expect(output).to have_selector '.tramway-datetimepicker__popover[popover]', visible: :all
      expect(output).not_to have_selector 'input[type="date"]'
      expect(output).not_to have_selector '.tramway-datetimepicker__time', visible: :all
    end

    it 'keeps the form value in a hidden field with the usual name and id' do
      expect(output).to have_selector 'input[type="hidden"][name$="[remember_created_at]"][id$="_remember_created_at"]',
                                      visible: false
    end

    context 'with value from object' do
      let(:value) { Date.new(2024, 1, 15) }

      before { resource.remember_created_at = value }

      it 'gets value from object' do
        expect(output).to have_selector "input[type='hidden'][value='2024-01-15']", visible: false
        expect(output).to have_selector '.tramway-datetimepicker__trigger-text', text: 'Jan 15, 2024'
      end
    end
  end

  describe '#datetime_field' do
    let(:output) { builder.datetime_field :remember_created_at }

    it 'renders the calendar popover with the hour and minute selects' do
      expect(output).to have_selector '.tramway-datetimepicker[data-tramway-datetime-picker-mode-value="datetime"]'
      expect(output).to have_selector '.tramway-datetimepicker__time select', count: 2, visible: :all
    end

    context 'with value from options' do
      let(:value) { '2024-01-15T13:30' }
      let(:output) { builder.datetime_field :remember_created_at, value: }

      it 'gets value from options' do
        expect(output).to have_selector "input[type='hidden'][value='#{value}']", visible: false
        expect(output).to have_selector '.tramway-datetimepicker__trigger-text', text: 'Jan 15, 2024, 13:30'
      end
    end
  end

  describe '#time_field' do
    let(:output) { builder.time_field :remember_created_at }

    context 'with the default classes' do
      it_behaves_like 'form label and text input type classes',
                      label: EXPECTED_FORM_CLASSES[:label],
                      type: 'time',
                      input: EXPECTED_FORM_CLASSES[:text_input]
    end

    context 'with value from options' do
      let(:value) { '13:30' }
      let(:output) { builder.time_field :remember_created_at, value: }

      it 'gets value from options' do
        expect(output).to have_selector "input[value='#{value}']"
      end
    end
  end

  describe '#password_field' do
    let(:output) do
      builder.password_field :password
    end

    context 'with the default classes' do
      it_behaves_like 'form label and text input classes', EXPECTED_FORM_CLASSES
    end
  end

  describe '#rich_text_area' do
    let(:output) { builder.rich_text_area :personal_info }
    let(:editor) { Capybara.string(output).find('trix-editor') }

    it 'calls the default rich text area helper' do
      expect(output).to have_selector 'trix-editor[input="personal_info"]'
    end

    it 'renders rich text input classes matching Tramway form colors' do
      expect(editor[:class].split).to include(*RICH_TEXT_AREA_CLASSES)
    end

    it 'renders a label for the attribute' do
      expect(output).to have_selector 'label', text: 'Personal info'
    end

    it 'renders label linked to the editor via for attribute' do
      expect(output).to have_selector 'label[for="user_personal_info"]'
    end

    context 'with custom classes and unsupported Tramway sizing option' do
      let(:output) { builder.rich_text_area :personal_info, class: 'custom-rich-text', size: :large }

      it 'preserves custom classes' do
        expect(output).to have_selector 'trix-editor.custom-rich-text'
      end

      it 'does not pass the Tramway sizing option to Action Text' do
        expect(output).not_to have_selector 'trix-editor[size]'
      end

      it 'preserves custom data attributes' do
        output = builder.rich_text_area :personal_info, data: { controller: 'mentions' }

        expect(output).to have_selector 'trix-editor[data-controller="mentions"]'
      end
    end

    context 'with label: false' do
      let(:output) { builder.rich_text_area :personal_info, label: false }

      it 'does not render a label' do
        expect(output).not_to have_selector 'label'
      end
    end

    context 'with hint' do
      let(:output) { builder.rich_text_area :personal_info, hint: 'Formatting is supported.' }

      it 'renders hint text below the editor' do
        expect(output).to have_selector 'trix-editor + p.tramway-form__hint',
                                        text: 'Formatting is supported.'
      end

      it 'does not forward hint as an editor attribute' do
        expect(output).not_to have_selector 'trix-editor[hint]'
      end
    end
  end

  describe '#rich_textarea' do
    let(:output) { builder.rich_textarea :personal_info }

    it 'is an alias for rich_text_area' do
      expect(output).to have_selector 'trix-editor[input="personal_info"]'
    end
  end

  describe '#tramway_field' do
    let(:output) { builder.tramway_field(:rich_text_area, :personal_info) }

    it 'renders rich text areas from field definitions' do
      expect(output).to have_selector 'trix-editor[input="personal_info"]'
    end
  end

  describe '#file_field' do
    let(:output) do
      builder.file_field :file
    end

    context 'with the default classes' do
      it_behaves_like 'file field classes', EXPECTED_FORM_CLASSES[:file_button]
    end

    context 'with small size' do
      let(:form_options) { { size: :small } }
      let(:output) { builder.file_field :file }

      it 'applies small spacing' do
        expect(output).to have_selector 'label.tramway-form__file-button--sm'
      end
    end
  end

  describe '#check_box' do
    let(:output) { builder.check_box :permissions }

    context 'with the default classes' do
      it_behaves_like 'checkbox field classes',
                      label: EXPECTED_FORM_CLASSES[:label],
                      checkbox_input: EXPECTED_FORM_CLASSES[:checkbox_input]
    end

    context 'with small size' do
      let(:form_options) { { size: :small } }

      it 'aligns a compact checkbox and label' do
        expect(output).to have_selector 'input.tramway-form__check-input.tramway-form__check-input--sm'
        expect(output).to have_selector 'label.tramway-form__check .tramway-form__check-label'
      end
    end

    context 'with large size' do
      let(:form_options) { { size: :large } }

      it 'aligns a large checkbox and label' do
        expect(output).to have_selector 'input.tramway-form__check-input.tramway-form__check-input--lg'
        expect(output).to have_selector 'label.tramway-form__check .tramway-form__check-label'
      end
    end

    context 'with hint' do
      let(:output) { builder.check_box :permissions, hint: 'Allow access to admin actions.' }

      it 'renders hint text below the checkbox row' do
        expect(output).to have_selector '.tramway-form__control > label.tramway-form__check + p.tramway-form__hint',
                                        text: 'Allow access to admin actions.'
      end

      it 'does not forward hint as an input attribute' do
        expect(output).not_to have_selector 'input[hint]', visible: false
      end
    end
  end

  describe '#checkbox' do
    let(:output) { builder.checkbox :permissions }

    context 'with the default classes' do
      it_behaves_like 'checkbox field classes',
                      label: EXPECTED_FORM_CLASSES[:label],
                      checkbox_input: EXPECTED_FORM_CLASSES[:checkbox_input]
    end
  end

  describe '#submit' do
    let(:output) do
      builder.submit 'Create'
    end

    context 'with the default classes' do
      it_behaves_like 'submit button classes', EXPECTED_FORM_CLASSES[:submit_button]
    end

    context 'with attributes checks' do
      let(:output) { builder.submit 'Create' }

      it 'renders a submit button' do
        expect(output).to have_selector 'button[name="commit"][type="submit"]'
      end
    end

    context 'with large size' do
      let(:form_options) { { size: :large } }
      let(:output) { builder.submit 'Create' }

      it 'renders the configured button size' do
        expect(output).to have_selector 'button.tramway-button.tramway-button--lg'
      end
    end
  end

  describe '#select' do
    context 'with default behaviour' do
      let(:output) { builder.select :role, %i[admin user] }

      context 'with the default classes' do
        it_behaves_like 'select field classes',
                        label: EXPECTED_FORM_CLASSES[:label],
                        select: EXPECTED_FORM_CLASSES[:select_input]
      end
    end

    context 'with small size' do
      let(:form_options) { { size: :small } }
      let(:output) { builder.select :role, %i[admin user] }

      it 'applies small spacing' do
        expect(output).to have_selector 'select.tramway-form__select.tramway-form__select--sm'
      end
    end

    context 'with value from options' do
      let(:selected) { :admin }
      let(:output) { builder.select :role, %i[admin user], selected: }

      it 'gets value from options' do
        expect(output).to have_selector 'option[value="admin"][selected]'
      end
    end

    context 'with value from object' do
      before { resource.role = :admin }

      let(:output) { builder.select :role, %i[admin user] }

      it 'gets value from object' do
        expect(output).to have_selector 'option[value="admin"][selected]'
      end
    end

    context 'with hint' do
      let(:output) { builder.select :role, %i[admin user], hint: 'Choose the account role.' }

      it 'renders hint text below the select' do
        expect(output).to have_selector 'select + p.tramway-form__hint', text: 'Choose the account role.'
      end

      it 'does not forward hint as a select attribute' do
        expect(output).not_to have_selector 'select[hint]'
      end
    end
  end
end
