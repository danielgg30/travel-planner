module ImagesHelper
  def responsive_image(slug, alt:, sizes: "100vw", css_class: nil, loading: "lazy", fetchpriority: nil)
    image_tag "#{slug}-sm.jpg",
      srcset: "#{asset_path("#{slug}-sm.jpg")} 900w, #{asset_path("#{slug}-lg.jpg")} 2000w",
      sizes: sizes,
      alt: alt,
      class: css_class,
      loading: loading,
      decoding: "async",
      fetchpriority: fetchpriority
  end
end
