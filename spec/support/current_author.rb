RSpec.configure do |config|
  config.before do
    Current.author = author if defined?(author)
  end
  config.after { Current.reset }
end
