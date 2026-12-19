# Be sure to restart your server when you modify this file.

# Version of your assets, change this if you want to expire all your assets.
Rails.application.config.assets.version = "1.0"

# Add additional assets to the asset load path.
# Rails.application.config.assets.paths << Emoji.images_path

# Bootstrap 4.4.1 se sirve localmente desde app/assets/stylesheets/bootstrap.css.
# Los iconos y tipografías también se sirven localmente.

# Fuentes locales (Fraunces y DM Sans).
Rails.application.config.assets.paths << Rails.root.join("app/assets/fonts")
