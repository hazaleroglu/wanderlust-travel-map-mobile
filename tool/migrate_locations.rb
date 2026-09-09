# frozen_string_literal: true

require 'json'
require 'digest'

source, destination = ARGV
abort 'usage: migrate_locations.rb SOURCE OUTPUT' unless source && destination

string = /'(?:\\.|[^'])*'|"(?:\\.|[^"])*"/
pattern = /\{\s*name:\s*(?<name>#{string})\s*,\s*
  category:\s*(?<category>#{string})\s*,\s*
  lat:\s*(?<lat>-?\d+(?:\.\d+)?)\s*,\s*
  lng:\s*(?<lng>-?\d+(?:\.\d+)?)\s*,\s*
  city:\s*(?<city>#{string})\s*,\s*
  description:\s*(?<description>#{string})\s*,\s*
  tip:\s*(?<tip>#{string})\s*,\s*
  experience:\s*(?<experience>#{string})\s*\}/mx

def decode_js_string(token)
  return JSON.parse(token) if token.start_with?('"')

  token[1...-1].gsub(/\\(.)/) do
    { 'n' => "\n", 'r' => "\r", 't' => "\t", "'" => "'", '"' => '"', '\\' => '\\' }
      .fetch(Regexp.last_match(1), Regexp.last_match(1))
  end
end

def normalize(value)
  value.tr('çğıöşüÇĞİÖŞÜ', 'cgiosuCGIOSU')
       .downcase
       .gsub(/[^a-z0-9]+/, ' ')
       .strip
       .gsub(/\s+/, ' ')
end

turkish_provinces = %w[
  adana adıyaman afyonkarahisar ağrı aksaray amasya ankara antalya ardahan artvin
  aydın balıkesir bartın batman bayburt bilecik bingöl bitlis bolu burdur bursa
  çanakkale çankırı çorum denizli diyarbakır düzce edirne elazığ erzincan erzurum
  eskişehir gaziantep giresun gümüşhane hakkari hatay ığdır isparta istanbul izmir
  kahramanmaraş karabük karaman kars kastamonu kayseri kırıkkale kırklareli kırşehir
  kilis kocaeli konya kütahya malatya manisa mardin mersin muğla muş nevşehir niğde
  ordu osmaniye rize sakarya samsun siirt sinop sivas şanlıurfa şırnak tekirdağ
  tokat trabzon tunceli uşak van yalova yozgat zonguldak
]

country_codes = {
  'almanya' => 'DE', 'abd' => 'US', 'amerika birleşik devletleri' => 'US',
  'arjantin' => 'AR', 'avustralya' => 'AU', 'avusturya' => 'AT', 'belçika' => 'BE',
  'brezilya' => 'BR', 'birleşik arap emirlikleri' => 'AE', 'çin' => 'CN',
  'danimarka' => 'DK', 'endonezya' => 'ID', 'fas' => 'MA', 'finlandiya' => 'FI',
  'fransa' => 'FR', 'güney afrika' => 'ZA', 'güney kore' => 'KR', 'hindistan' => 'IN',
  'hollanda' => 'NL', 'ingiltere' => 'GB', 'ispanya' => 'ES', 'isveç' => 'SE',
  'isviçre' => 'CH', 'italya' => 'IT', 'izlanda' => 'IS', 'japonya' => 'JP',
  'kanada' => 'CA', 'kenya' => 'KE', 'meksika' => 'MX', 'mısır' => 'EG',
  'norveç' => 'NO', 'peru' => 'PE', 'portekiz' => 'PT', 'singapur' => 'SG',
  'tayland' => 'TH', 'tanzanya' => 'TZ', 'türkiye' => 'TR',
  'yeni zelanda' => 'NZ', 'yunanistan' => 'GR'
}

content = File.read(source, encoding: 'UTF-8')
places = content.to_enum(:scan, pattern).map do
  match = Regexp.last_match.dup
  name = decode_js_string(match[:name])
  city = decode_js_string(match[:city])
  lat = match[:lat].to_f
  lng = match[:lng].to_f
  tail = city.split(',').last.strip.downcase
  code = turkish_provinces.include?(tail) ? 'TR' : country_codes.fetch(tail, 'XX')
  category = decode_js_string(match[:category])
  identity = format('%s|%.6f|%.6f', name, lat, lng)
  tip = decode_js_string(match[:tip])
  experience = decode_js_string(match[:experience])

  {
    id: "plc_#{Digest::SHA1.hexdigest(identity)[0, 16]}",
    name: name,
    category: category,
    latitude: lat,
    longitude: lng,
    city: city,
    countryCode: code,
    description: decode_js_string(match[:description]),
    tip: tip.empty? ? nil : tip,
    experience: experience.empty? ? nil : experience,
    thumbnailUrl: nil,
    searchText: normalize("#{name} #{city} #{category}")
  }
end

abort 'No locations parsed; source format may have changed' if places.empty?

File.write(destination, JSON.pretty_generate(version: 1, places: places) + "\n")
puts "Migrated #{places.length} places to #{destination}"
