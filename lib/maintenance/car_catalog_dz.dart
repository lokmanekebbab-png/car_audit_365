// Marques, modèles et motorisations les plus courants en Algérie.
// Données intégrées à l'app (aucune API). Format moteur :
// « libellé|carburant|cylindrée (L)|puissance (ch) ».
// Généré par tool/car_catalog_gen.py.

const Map<String, Map<String, List<String>>> kCarCatalog = {
  'Audi': {
    'A3': ['1.4 TFSI 125 ch|Essence|1.4|125', '2.0 TDI 150 ch|Diesel|2.0|150'],
    'A4': ['2.0 TFSI 190 ch|Essence|2.0|190', '2.0 TDI 150 ch|Diesel|2.0|150'],
    'Q3': ['1.4 TFSI 150 ch|Essence|1.4|150', '2.0 TDI 150 ch|Diesel|2.0|150'],
  },
  'BAIC': {
    'X35': ['1.5 116 ch|Essence|1.5|116'],
    'BJ40': ['2.0 T 218 ch|Essence|2.0|218'],
  },
  'BMW': {
    'Série 1': ['1.5 136 ch|Essence|1.5|136', '2.0 d 150 ch|Diesel|2.0|150'],
    'Série 3': ['2.0 184 ch|Essence|2.0|184', '2.0 d 190 ch|Diesel|2.0|190'],
    'X3': ['2.0 d 190 ch|Diesel|2.0|190'],
  },
  'Changan': {
    'Alsvin': ['1.5 107 ch|Essence|1.5|107'],
    'CS35 Plus': ['1.6 125 ch|Essence|1.6|125'],
  },
  'Chery': {
    'QQ': ['1.0 68 ch|Essence|1.0|68'],
    'Tiggo 2': ['1.5 106 ch|Essence|1.5|106'],
    'Tiggo 4 Pro': [
      '1.5 113 ch|Essence|1.5|113',
      '1.5 T 147 ch|Essence|1.5|147'
    ],
    'Tiggo 7 Pro': ['1.6 T 186 ch|Essence|1.6|186'],
    'Arrizo 5': ['1.5 116 ch|Essence|1.5|116'],
  },
  'Chevrolet': {
    'Spark': ['1.0 68 ch|Essence|1.0|68', '1.2 82 ch|Essence|1.2|82'],
    'Aveo': ['1.2 84 ch|Essence|1.2|84', '1.4 101 ch|Essence|1.4|101'],
    'Sail': ['1.4 102 ch|Essence|1.4|102'],
    'Optra': ['1.6 109 ch|Essence|1.6|109'],
    'Captiva': ['2.4 167 ch|Essence|2.4|167', '2.2 VCDi 184 ch|Diesel|2.2|184'],
  },
  'Citroën': {
    'C3': [
      '1.2 PureTech 82 ch|Essence|1.2|82',
      '1.4 HDi 70 ch|Diesel|1.4|70',
      '1.6 HDi 92 ch|Diesel|1.6|92'
    ],
    'C4': ['1.6 VTi 120 ch|Essence|1.6|120', '1.6 HDi 110 ch|Diesel|1.6|110'],
    'C-Elysée': [
      '1.2 VTi 72 ch|Essence|1.2|72',
      '1.6 VTi 115 ch|Essence|1.6|115',
      '1.6 HDi 92 ch|Diesel|1.6|92'
    ],
    'Berlingo': ['1.6 HDi 75 ch|Diesel|1.6|75', '1.6 HDi 90 ch|Diesel|1.6|90'],
    'Jumpy': ['1.6 HDi 90 ch|Diesel|1.6|90', '2.0 HDi 120 ch|Diesel|2.0|120'],
  },
  'Dacia': {
    'Logan': [
      '1.4 MPI 75 ch|Essence|1.4|75',
      '1.6 MPI 85 ch|Essence|1.6|85',
      '1.5 dCi 70 ch|Diesel|1.5|70',
      '1.5 dCi 90 ch|Diesel|1.5|90'
    ],
    'Sandero': [
      '1.2 16V 75 ch|Essence|1.2|75',
      '1.6 MPI 85 ch|Essence|1.6|85',
      '1.5 dCi 90 ch|Diesel|1.5|90'
    ],
    'Sandero Stepway': [
      '0.9 TCe 90 ch|Essence|0.9|90',
      '1.5 dCi 90 ch|Diesel|1.5|90'
    ],
    'Duster': [
      '1.6 16V 105 ch|Essence|1.6|105',
      '1.5 dCi 110 ch|Diesel|1.5|110',
      '1.3 TCe 130 ch|Essence|1.3|130'
    ],
    'Dokker': ['1.6 MPI 85 ch|Essence|1.6|85', '1.5 dCi 75 ch|Diesel|1.5|75'],
    'Lodgy': ['1.6 MPI 85 ch|Essence|1.6|85', '1.5 dCi 110 ch|Diesel|1.5|110'],
  },
  'DFSK': {
    'Glory 580': ['1.5 T 150 ch|Essence|1.5|150'],
    'Mini Truck': ['1.3 87 ch|Essence|1.3|87'],
  },
  'Fiat': {
    'Panda': ['1.2 69 ch|Essence|1.2|69'],
    'Punto': ['1.2 69 ch|Essence|1.2|69', '1.3 Multijet 75 ch|Diesel|1.3|75'],
    'Tipo': ['1.4 95 ch|Essence|1.4|95', '1.6 Multijet 120 ch|Diesel|1.6|120'],
    'Doblò': [
      '1.4 95 ch|Essence|1.4|95',
      '1.3 Multijet 90 ch|Diesel|1.3|90',
      '1.6 Multijet 105 ch|Diesel|1.6|105'
    ],
    '500': ['1.2 69 ch|Essence|1.2|69'],
    'Fiorino': ['1.3 Multijet 80 ch|Diesel|1.3|80'],
    'Ducato': ['2.3 Multijet 130 ch|Diesel|2.3|130'],
  },
  'Ford': {
    'Fiesta': ['1.25 82 ch|Essence|1.25|82', '1.4 TDCi 70 ch|Diesel|1.4|70'],
    'Focus': ['1.6 105 ch|Essence|1.6|105', '1.6 TDCi 115 ch|Diesel|1.6|115'],
    'Ranger': [
      '2.2 TDCi 160 ch|Diesel|2.2|160',
      '3.2 TDCi 200 ch|Diesel|3.2|200'
    ],
    'Transit': ['2.2 TDCi 125 ch|Diesel|2.2|125'],
  },
  'Geely': {
    'GX3 Pro': ['1.5 102 ch|Essence|1.5|102'],
    'Coolray': ['1.5 T 177 ch|Essence|1.5|177'],
    'Emgrand': ['1.5 102 ch|Essence|1.5|102'],
  },
  'Great Wall': {
    'Wingle 5': ['2.0 D 136 ch|Diesel|2.0|136'],
    'Wingle 7': ['2.0 D 143 ch|Diesel|2.0|143'],
    'Poer': ['2.0 D 150 ch|Diesel|2.0|150'],
  },
  'Haval': {
    'H6': ['1.5 T 150 ch|Essence|1.5|150', '2.0 T 197 ch|Essence|2.0|197'],
    'Jolion': ['1.5 T 150 ch|Essence|1.5|150'],
  },
  'Honda': {
    'Civic': ['1.8 140 ch|Essence|1.8|140', '1.6 i-DTEC 120 ch|Diesel|1.6|120'],
    'CR-V': ['2.0 155 ch|Essence|2.0|155'],
  },
  'Hyundai': {
    'i10': ['1.0 66 ch|Essence|1.0|66', '1.2 87 ch|Essence|1.2|87'],
    'Grand i10': ['1.2 87 ch|Essence|1.2|87'],
    'Accent': ['1.4 100 ch|Essence|1.4|100', '1.6 CRDi 128 ch|Diesel|1.6|128'],
    'i20': ['1.2 84 ch|Essence|1.2|84', '1.4 CRDi 90 ch|Diesel|1.4|90'],
    'Elantra': ['1.6 128 ch|Essence|1.6|128', '1.6 CRDi 128 ch|Diesel|1.6|128'],
    'Tucson': ['2.0 155 ch|Essence|2.0|155', '2.0 CRDi 136 ch|Diesel|2.0|136'],
    'Creta': ['1.6 123 ch|Essence|1.6|123'],
    'H-1': ['2.5 CRDi 136 ch|Diesel|2.5|136'],
  },
  'Isuzu': {
    'D-Max': ['2.5 D 136 ch|Diesel|2.5|136', '1.9 D 163 ch|Diesel|1.9|163'],
    'NPR': ['4.8 D 150 ch|Diesel|4.8|150'],
  },
  'JAC': {
    'J7': ['1.5 T 150 ch|Essence|1.5|150'],
    'S3': ['1.6 113 ch|Essence|1.6|113'],
    'T8': ['2.0 T 141 ch|Diesel|2.0|141'],
  },
  'Kia': {
    'Picanto': ['1.0 67 ch|Essence|1.0|67', '1.2 85 ch|Essence|1.2|85'],
    'Rio': ['1.2 85 ch|Essence|1.2|85', '1.4 CRDi 90 ch|Diesel|1.4|90'],
    'Cerato': ['1.6 128 ch|Essence|1.6|128', '1.6 CRDi 128 ch|Diesel|1.6|128'],
    'Sportage': [
      '2.0 163 ch|Essence|2.0|163',
      '2.0 CRDi 136 ch|Diesel|2.0|136'
    ],
    'Sorento': ['2.4 175 ch|Essence|2.4|175', '2.2 CRDi 197 ch|Diesel|2.2|197'],
  },
  'Mazda': {
    'Mazda 2': ['1.5 90 ch|Essence|1.5|90'],
    'Mazda 3': ['1.6 105 ch|Essence|1.6|105', '2.0 120 ch|Essence|2.0|120'],
    'CX-5': ['2.0 165 ch|Essence|2.0|165', '2.2 D 150 ch|Diesel|2.2|150'],
  },
  'Mercedes-Benz': {
    'Classe A': ['1.3 136 ch|Essence|1.3|136', '1.5 d 116 ch|Diesel|1.5|116'],
    'Classe C': ['1.6 156 ch|Essence|1.6|156', '2.1 d 170 ch|Diesel|2.1|170'],
    'Classe E': ['2.0 184 ch|Essence|2.0|184', '2.1 d 194 ch|Diesel|2.1|194'],
    'Sprinter': ['2.1 CDI 143 ch|Diesel|2.1|143'],
  },
  'Mitsubishi': {
    'L200': [
      '2.4 DI-D 154 ch|Diesel|2.4|154',
      '2.5 DI-D 136 ch|Diesel|2.5|136'
    ],
    'Pajero': ['3.2 DI-D 200 ch|Diesel|3.2|200'],
    'ASX': ['1.6 117 ch|Essence|1.6|117'],
  },
  'Nissan': {
    'Micra': ['1.2 80 ch|Essence|1.2|80'],
    'Sunny': ['1.5 99 ch|Essence|1.5|99', '1.6 107 ch|Essence|1.6|107'],
    'Qashqai': ['1.6 117 ch|Essence|1.6|117', '1.5 dCi 110 ch|Diesel|1.5|110'],
    'Navara': [
      '2.5 dCi 190 ch|Diesel|2.5|190',
      '2.3 dCi 160 ch|Diesel|2.3|160'
    ],
    'Juke': ['1.6 117 ch|Essence|1.6|117', '1.5 dCi 110 ch|Diesel|1.5|110'],
  },
  'Opel': {
    'Corsa': ['1.2 70 ch|Essence|1.2|70', '1.3 CDTI 75 ch|Diesel|1.3|75'],
    'Astra': ['1.4 100 ch|Essence|1.4|100', '1.6 CDTI 110 ch|Diesel|1.6|110'],
  },
  'Peugeot': {
    '206': [
      '1.1 60 ch|Essence|1.1|60',
      '1.4 75 ch|Essence|1.4|75',
      '1.4 HDi 70 ch|Diesel|1.4|70'
    ],
    '207': ['1.4 75 ch|Essence|1.4|75', '1.6 HDi 90 ch|Diesel|1.6|90'],
    '208': [
      '1.2 PureTech 82 ch|Essence|1.2|82',
      '1.6 VTi 120 ch|Essence|1.6|120',
      '1.6 HDi 92 ch|Diesel|1.6|92'
    ],
    '301': [
      '1.2 VTi 72 ch|Essence|1.2|72',
      '1.6 VTi 115 ch|Essence|1.6|115',
      '1.6 HDi 92 ch|Diesel|1.6|92'
    ],
    '308': ['1.6 VTi 120 ch|Essence|1.6|120', '1.6 HDi 110 ch|Diesel|1.6|110'],
    '2008': [
      '1.2 PureTech 110 ch|Essence|1.2|110',
      '1.6 HDi 92 ch|Diesel|1.6|92'
    ],
    '3008': [
      '1.6 THP 156 ch|Essence|1.6|156',
      '1.6 BlueHDi 120 ch|Diesel|1.6|120'
    ],
    'Partner': ['1.6 HDi 75 ch|Diesel|1.6|75', '1.6 HDi 90 ch|Diesel|1.6|90'],
    'Boxer': ['2.2 HDi 130 ch|Diesel|2.2|130'],
  },
  'Renault': {
    'Clio 3': [
      '1.2 16V 75 ch|Essence|1.2|75',
      '1.4 16V 98 ch|Essence|1.4|98',
      '1.5 dCi 85 ch|Diesel|1.5|85'
    ],
    'Clio 4': [
      '1.2 16V 75 ch|Essence|1.2|75',
      '0.9 TCe 90 ch|Essence|0.9|90',
      '1.5 dCi 90 ch|Diesel|1.5|90'
    ],
    'Clio 5': [
      '1.0 SCe 65 ch|Essence|1.0|65',
      '1.0 TCe 90 ch|Essence|1.0|90',
      '1.5 dCi 85 ch|Diesel|1.5|85'
    ],
    'Symbol': [
      '1.2 16V 75 ch|Essence|1.2|75',
      '1.4 MPI 75 ch|Essence|1.4|75',
      '1.5 dCi 65 ch|Diesel|1.5|65'
    ],
    'Mégane 3': [
      '1.6 16V 110 ch|Essence|1.6|110',
      '1.5 dCi 110 ch|Diesel|1.5|110'
    ],
    'Mégane 4': [
      '1.2 TCe 130 ch|Essence|1.2|130',
      '1.5 dCi 110 ch|Diesel|1.5|110'
    ],
    'Kangoo': [
      '1.6 16V 105 ch|Essence|1.6|105',
      '1.5 dCi 75 ch|Diesel|1.5|75',
      '1.5 dCi 90 ch|Diesel|1.5|90'
    ],
    'Captur': ['0.9 TCe 90 ch|Essence|0.9|90', '1.5 dCi 90 ch|Diesel|1.5|90'],
    'Koleos': ['2.5 170 ch|Essence|2.5|170', '2.0 dCi 150 ch|Diesel|2.0|150'],
    'Master': ['2.3 dCi 130 ch|Diesel|2.3|130'],
  },
  'Seat': {
    'Ibiza': [
      '1.2 70 ch|Essence|1.2|70',
      '1.4 85 ch|Essence|1.4|85',
      '1.6 TDI 90 ch|Diesel|1.6|90'
    ],
    'Leon': [
      '1.2 TSI 110 ch|Essence|1.2|110',
      '1.4 TSI 150 ch|Essence|1.4|150',
      '1.6 TDI 115 ch|Diesel|1.6|115',
      '2.0 TDI 150 ch|Diesel|2.0|150'
    ],
    'Arona': ['1.0 TSI 95 ch|Essence|1.0|95', '1.6 TDI 95 ch|Diesel|1.6|95'],
    'Ateca': [
      '1.4 TSI 150 ch|Essence|1.4|150',
      '2.0 TDI 150 ch|Diesel|2.0|150'
    ],
  },
  'Skoda': {
    'Fabia': ['1.2 70 ch|Essence|1.2|70', '1.6 TDI 90 ch|Diesel|1.6|90'],
    'Octavia': [
      '1.4 TSI 150 ch|Essence|1.4|150',
      '1.6 TDI 115 ch|Diesel|1.6|115',
      '2.0 TDI 150 ch|Diesel|2.0|150'
    ],
    'Rapid': ['1.2 TSI 90 ch|Essence|1.2|90', '1.6 TDI 105 ch|Diesel|1.6|105'],
  },
  'Suzuki': {
    'Alto': ['1.0 68 ch|Essence|1.0|68'],
    'Celerio': ['1.0 68 ch|Essence|1.0|68'],
    'Swift': ['1.2 90 ch|Essence|1.2|90', '1.3 DDiS 75 ch|Diesel|1.3|75'],
    'Dzire': ['1.2 83 ch|Essence|1.2|83'],
    'Vitara': ['1.6 120 ch|Essence|1.6|120', '1.6 DDiS 120 ch|Diesel|1.6|120'],
    'Jimny': ['1.3 85 ch|Essence|1.3|85', '1.5 102 ch|Essence|1.5|102'],
  },
  'Toyota': {
    'Yaris': [
      '1.0 69 ch|Essence|1.0|69',
      '1.3 99 ch|Essence|1.3|99',
      '1.4 D-4D 90 ch|Diesel|1.4|90'
    ],
    'Corolla': ['1.6 132 ch|Essence|1.6|132', '1.4 D-4D 90 ch|Diesel|1.4|90'],
    'Hilux': [
      '2.4 D-4D 150 ch|Diesel|2.4|150',
      '2.8 D-4D 177 ch|Diesel|2.8|177',
      '2.5 D-4D 144 ch|Diesel|2.5|144'
    ],
    'Land Cruiser Prado': [
      '3.0 D-4D 173 ch|Diesel|3.0|173',
      '4.0 V6 282 ch|Essence|4.0|282'
    ],
    'RAV4': ['2.0 152 ch|Essence|2.0|152', '2.2 D-4D 150 ch|Diesel|2.2|150'],
  },
  'Volkswagen': {
    'Polo': [
      '1.2 60 ch|Essence|1.2|60',
      '1.4 85 ch|Essence|1.4|85',
      '1.6 TDI 90 ch|Diesel|1.6|90'
    ],
    'Golf 6': [
      '1.4 80 ch|Essence|1.4|80',
      '1.4 TSI 122 ch|Essence|1.4|122',
      '1.6 TDI 105 ch|Diesel|1.6|105',
      '2.0 TDI 140 ch|Diesel|2.0|140'
    ],
    'Golf 7': [
      '1.2 TSI 105 ch|Essence|1.2|105',
      '1.4 TSI 140 ch|Essence|1.4|140',
      '1.6 TDI 110 ch|Diesel|1.6|110',
      '2.0 TDI 150 ch|Diesel|2.0|150'
    ],
    'Golf 8': [
      '1.0 TSI 110 ch|Essence|1.0|110',
      '1.5 TSI 150 ch|Essence|1.5|150',
      '2.0 TDI 115 ch|Diesel|2.0|115',
      '2.0 TDI 150 ch|Diesel|2.0|150'
    ],
    'Passat': [
      '1.4 TSI 150 ch|Essence|1.4|150',
      '2.0 TDI 150 ch|Diesel|2.0|150'
    ],
    'Tiguan': [
      '1.4 TSI 150 ch|Essence|1.4|150',
      '2.0 TDI 150 ch|Diesel|2.0|150'
    ],
    'Caddy': ['1.6 TDI 75 ch|Diesel|1.6|75', '2.0 TDI 102 ch|Diesel|2.0|102'],
    'Amarok': ['2.0 TDI 180 ch|Diesel|2.0|180'],
  },
};
