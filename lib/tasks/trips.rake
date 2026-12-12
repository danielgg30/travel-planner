namespace :trips do
  desc "Vincula viajes existentes con su mensaje/opción de origen cuando la coincidencia es única"
  task backfill_sources: :environment do
    result = TripSourceLinker.call
    puts "Viajes vinculados: #{result.linked}, ambiguos: #{result.ambiguous}, omitidos: #{result.skipped}"
  end
end
