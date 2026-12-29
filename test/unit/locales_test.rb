# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class LocalesTest < ActiveSupport::TestCase
  ROOT = File.expand_path('../..', __dir__)

  def keys(file)
    YAML.load_file(file).values.first.keys.sort
  end

  def test_shipped_locales_have_the_same_keys_as_english
    files = Dir[File.join(ROOT, 'config/locales/*.yml')] + Dir[File.join(ROOT, 'converters/*/config/locales/*.yml')]
    files.each do |file|
      english = File.join(File.dirname(file), 'en.yml')
      assert_equal keys(english), keys(file), "#{file.delete_prefix(ROOT)} is out of sync with en.yml"
    end
  end

  # the converters keep their texts under redmine_more_previews.<converter> (vince's
  # vcard field names, from upstream, are incomplete in some locales and fall back)
  def test_shipped_locales_have_the_same_converter_texts_as_english
    files = Dir[File.join(ROOT, 'config/locales/*.yml')] + Dir[File.join(ROOT, 'converters/*/config/locales/*.yml')]
    files.each do |file|
      english = File.join(File.dirname(file), 'en.yml')
      assert_equal deep_keys(YAML.load_file(english).values.first.slice('redmine_more_previews')),
                   deep_keys(YAML.load_file(file).values.first.slice('redmine_more_previews')),
                   "#{file.delete_prefix(ROOT)} is out of sync with en.yml"
    end
  end

  def deep_keys(hash, prefix = nil)
    hash.flat_map { |key, value| value.is_a?(Hash) ? deep_keys(value, "#{prefix}#{key}.") : ["#{prefix}#{key}"] }.sort
  end

  def test_dutch_has_every_english_text_with_its_interpolations
    Dir[File.join(ROOT, '{.,converters/*}/config/locales/en.yml')].each do |file|
      english = texts(YAML.load_file(file)['en'])
      dutch = texts(YAML.load_file(file.sub(/en\.yml\z/, 'nl.yml'))['nl'])
      assert_equal english.transform_values { |text| names(text) }, dutch.transform_values { |text| names(text) }, file
    end
  end

  def test_the_greeting_of_the_settings_is_dutch
    greeting = I18n.with_locale(:nl) do
      ApplicationController.render(partial: '/settings/redmine_more_previews/welcome/greeting')
    end
    assert_match(/\AWelkom bij de configuratie van de plugin Redmine More Previews\./, greeting)
  end

  def test_the_permission_has_a_text
    assert_equal 'Use Redmine More Previews', I18n.t(:permission_use_redmine_more_previews, locale: :en)
  end

  def test_french_and_spanish_say_what_the_english_texts_say
    assert_equal 'Recharger sans protection', I18n.t(:button_unsafe_update, locale: :fr)
    french, spanish = %w[fr es].map { |locale| YAML.load_file(File.join(ROOT, "converters/vince/config/locales/#{locale}.yml"))[locale]['vcard'] }
    assert_equal ['Nom de famille', 'Nom complet', 'Autre'],
                 [french['N_FIELD']['familyname'], french['FN'], french['GENDER_VALUE']['O']]
    assert_equal 'Otro', spanish['GENDER_VALUE']['O']
  end

  def texts(tree, prefix = nil)
    tree.each_with_object({}) do |(key, value), all|
      value.is_a?(Hash) ? all.merge!(texts(value, "#{prefix}#{key}.")) : all["#{prefix}#{key}"] = value
    end
  end

  def names(text) = text.scan(/%\{\w+\}/).sort

  def test_brazilian_portuguese_is_found_under_redmine_locale_name
    # Redmine's locale is "pt-BR"; config/locales/pt-BR.yml carries that key (GEOxyz b564c08)
    assert_equal 'pt-BR', YAML.load_file(File.join(ROOT, 'config/locales/pt-BR.yml')).keys.first
    assert I18n.exists?(:label_redmine_more_previews, :'pt-BR')
  end
end
