class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: [ :home, :credits ]

  CATEGORIES = [
    {
      title: "Playas",
      subtitle: "Caribe, Pacífico y días de descanso",
      image: "playa-cancun",
      prompt: "Quiero un viaje de 4 días a la playa con presupuesto de $15,000 MXN, busco descanso y buena comida"
    },
    {
      title: "Ciudades",
      subtitle: "Museos, barrios y vida urbana",
      image: "cdmx-bellas-artes",
      prompt: "Quiero un viaje cultural de 4 días a Ciudad de México con $12,000 MXN, me interesan los museos y la gastronomía"
    },
    {
      title: "Pueblos mágicos",
      subtitle: "Calles coloniales y calma",
      image: "pueblo-san-miguel",
      prompt: "Quiero un viaje de 3 días a San Miguel de Allende con $9,000 MXN, me gustan los pueblos y la fotografía"
    },
    {
      title: "Arqueología",
      subtitle: "Historia maya y grandes ciudades",
      image: "arqueologia-maya",
      prompt: "Quiero un viaje de 4 días para conocer zonas arqueológicas mayas con $14,000 MXN"
    },
    {
      title: "Naturaleza",
      subtitle: "Cañones, selva y aventura",
      image: "naturaleza-canones",
      prompt: "Quiero un viaje de 5 días de naturaleza y aventura con $13,000 MXN, me gustan las caminatas y los paisajes"
    },
    {
      title: "Gastronomía",
      subtitle: "Mercados, mezcal y sabor local",
      image: "gastronomia-mexicana",
      prompt: "Quiero un viaje gastronómico de 4 días con $12,000 MXN, busco mercados, comida tradicional y mezcal"
    }
  ].freeze

  PHOTO_CREDITS = [
    {
      name: "Foto de Andrés Sanz en Unsplash",
      author: "Andrés Sanz",
      username: "sanzolome",
      category: "Naturaleza",
      image: "naturaleza-desierto",
      location: "Zapotitlán Salinas, México",
      author_url: "https://unsplash.com/@sanzolome",
      photo_url: "https://unsplash.com/photos/saguaro-cacti-and-glowing-desert-mountain-uILhNE1VcwA"
    },
    {
      name: "Foto de Bhargava Marripati en Unsplash",
      author: "Bhargava Marripati",
      username: "bk_advtravlr",
      category: "Ciudad de México",
      image: "cdmx-zocalo",
      location: "Ciudad de México, México",
      author_url: "https://unsplash.com/@bk_advtravlr",
      photo_url: "https://unsplash.com/photos/people-walking-on-sidewalk-near-brown-concrete-building-during-daytime-7LDBKPWAHJ4"
    },
    {
      name: "Foto de Danny van Dijk en Unsplash",
      author: "Danny van Dijk",
      username: "dutchdanny",
      category: "Arqueología",
      image: "arqueologia-maya",
      location: nil,
      author_url: "https://unsplash.com/@dutchdanny",
      photo_url: "https://unsplash.com/photos/pyramid-surrounded-by-trees-XMhOGONIrp4"
    },
    {
      name: "Foto de david carballar en Unsplash",
      author: "david carballar",
      username: "david_carballar",
      category: "Ciudad de México",
      image: "cdmx-bellas-artes",
      location: nil,
      author_url: "https://unsplash.com/@david_carballar",
      photo_url: "https://unsplash.com/photos/people-gathered-around-gray-concrete-building-FZU-vIW-lk8"
    },
    {
      name: "Foto de Fernando Garcia en Unsplash",
      author: "Fernando Garcia",
      username: "fernando__g13",
      category: "Playa",
      image: "playa-cancun",
      location: "Cancún, Quintana Roo, México",
      author_url: "https://unsplash.com/@fernando__g13",
      photo_url: "https://unsplash.com/photos/aerial-view-of-people-on-beach-during-daytime-3pWyOGD4Q_I"
    },
    {
      name: "Foto de Girl with red hat en Unsplash",
      author: "Girl with red hat",
      username: "girlwithredhat",
      category: "Naturaleza",
      image: "naturaleza-canones",
      location: "Cañón del Sumidero, Chiapas, México",
      author_url: "https://unsplash.com/@girlwithredhat",
      photo_url: "https://unsplash.com/photos/river-in-between-green-moss-covered-rocks-FrnEce6TZ8s"
    },
    {
      name: "Foto de Israel Caballero en Unsplash",
      author: "Israel Caballero",
      username: "isracab",
      category: "Gastronomía",
      image: "gastronomia-mexicana",
      location: "Ciudad de México, México",
      author_url: "https://unsplash.com/@isracab",
      photo_url: "https://unsplash.com/photos/a-table-topped-with-lots-of-plates-of-food-TH6YmxEsv24"
    },
    {
      name: "Foto de Jeremy Lwanga en Unsplash",
      author: "Jeremy Lwanga",
      username: "jerang",
      category: "Cultura",
      image: "cultura-calaveras",
      location: "Ciudad de México, México",
      author_url: "https://unsplash.com/@jerang",
      photo_url: "https://unsplash.com/photos/assorted-color-plastic-toy-lot-azE50UpJDP0"
    },
    {
      name: "Foto de Miikka Luotio en Unsplash",
      author: "Miikka Luotio",
      username: "mluotio83",
      category: "Cultura",
      image: "cultura-papel-picado",
      location: "Los Cabos, Baja California Sur, México",
      author_url: "https://unsplash.com/@mluotio83",
      photo_url: "https://unsplash.com/photos/a-bunch-of-colorful-items-hanging-from-a-line-ZV5-gYT-hYw"
    },
    {
      name: "Foto de Miranda Garside en Unsplash",
      author: "Miranda Garside",
      username: "mjg_5",
      category: "Pueblos mágicos",
      image: "pueblo-san-miguel",
      location: "San Miguel de Allende, Guanajuato, México",
      author_url: "https://unsplash.com/@mjg_5",
      photo_url: "https://unsplash.com/photos/people-walking-on-street-near-buildings-during-daytime-Ux2le0HiXwE"
    },
    {
      name: "Foto de Roman Lopez en Unsplash",
      author: "Roman Lopez",
      username: "romanll",
      category: "Oaxaca",
      image: "oaxaca-calle",
      location: "Oaxaca, México",
      author_url: "https://unsplash.com/@romanll",
      photo_url: "https://unsplash.com/photos/a-man-walking-down-a-street-next-to-tall-buildings-92XOQbvqpdU"
    },
    {
      name: "Foto de Shane Lopez en Unsplash",
      author: "Shane Lopez",
      username: "sheilane",
      category: "Pueblos mágicos",
      image: "pueblo-colonial",
      location: "San Miguel de Allende, México",
      author_url: "https://unsplash.com/@sheilane",
      photo_url: "https://unsplash.com/photos/a-cobblestone-street-lined-with-colorful-flags-eTVi3vlx-sc"
    }
  ].freeze

  def home
    @categories = CATEGORIES
  end

  def credits
    @photos = PHOTO_CREDITS
  end
end
