# Marques / modèles / motorisations courants en Algérie.
# Moteur : "libellé|carburant|cylindrée L|ch"
E=lambda *a: list(a)
D={
'Renault':{
 'Clio 3':E('1.2 16V 75 ch|Essence|1.2|75','1.4 16V 98 ch|Essence|1.4|98','1.5 dCi 85 ch|Diesel|1.5|85'),
 'Clio 4':E('1.2 16V 75 ch|Essence|1.2|75','0.9 TCe 90 ch|Essence|0.9|90','1.5 dCi 90 ch|Diesel|1.5|90'),
 'Clio 5':E('1.0 SCe 65 ch|Essence|1.0|65','1.0 TCe 90 ch|Essence|1.0|90','1.5 dCi 85 ch|Diesel|1.5|85'),
 'Symbol':E('1.2 16V 75 ch|Essence|1.2|75','1.4 MPI 75 ch|Essence|1.4|75','1.5 dCi 65 ch|Diesel|1.5|65'),
 'Mégane 3':E('1.6 16V 110 ch|Essence|1.6|110','1.5 dCi 110 ch|Diesel|1.5|110'),
 'Mégane 4':E('1.2 TCe 130 ch|Essence|1.2|130','1.5 dCi 110 ch|Diesel|1.5|110'),
 'Kangoo':E('1.6 16V 105 ch|Essence|1.6|105','1.5 dCi 75 ch|Diesel|1.5|75','1.5 dCi 90 ch|Diesel|1.5|90'),
 'Captur':E('0.9 TCe 90 ch|Essence|0.9|90','1.5 dCi 90 ch|Diesel|1.5|90'),
 'Koleos':E('2.5 170 ch|Essence|2.5|170','2.0 dCi 150 ch|Diesel|2.0|150'),
 'Master':E('2.3 dCi 130 ch|Diesel|2.3|130'),
},
'Dacia':{
 'Logan':E('1.4 MPI 75 ch|Essence|1.4|75','1.6 MPI 85 ch|Essence|1.6|85','1.5 dCi 70 ch|Diesel|1.5|70','1.5 dCi 90 ch|Diesel|1.5|90'),
 'Sandero':E('1.2 16V 75 ch|Essence|1.2|75','1.6 MPI 85 ch|Essence|1.6|85','1.5 dCi 90 ch|Diesel|1.5|90'),
 'Sandero Stepway':E('0.9 TCe 90 ch|Essence|0.9|90','1.5 dCi 90 ch|Diesel|1.5|90'),
 'Duster':E('1.6 16V 105 ch|Essence|1.6|105','1.5 dCi 110 ch|Diesel|1.5|110','1.3 TCe 130 ch|Essence|1.3|130'),
 'Dokker':E('1.6 MPI 85 ch|Essence|1.6|85','1.5 dCi 75 ch|Diesel|1.5|75'),
 'Lodgy':E('1.6 MPI 85 ch|Essence|1.6|85','1.5 dCi 110 ch|Diesel|1.5|110'),
},
'Peugeot':{
 '206':E('1.1 60 ch|Essence|1.1|60','1.4 75 ch|Essence|1.4|75','1.4 HDi 70 ch|Diesel|1.4|70'),
 '207':E('1.4 75 ch|Essence|1.4|75','1.6 HDi 90 ch|Diesel|1.6|90'),
 '208':E('1.2 PureTech 82 ch|Essence|1.2|82','1.6 VTi 120 ch|Essence|1.6|120','1.6 HDi 92 ch|Diesel|1.6|92'),
 '301':E('1.2 VTi 72 ch|Essence|1.2|72','1.6 VTi 115 ch|Essence|1.6|115','1.6 HDi 92 ch|Diesel|1.6|92'),
 '308':E('1.6 VTi 120 ch|Essence|1.6|120','1.6 HDi 110 ch|Diesel|1.6|110'),
 '2008':E('1.2 PureTech 110 ch|Essence|1.2|110','1.6 HDi 92 ch|Diesel|1.6|92'),
 '3008':E('1.6 THP 156 ch|Essence|1.6|156','1.6 BlueHDi 120 ch|Diesel|1.6|120'),
 'Partner':E('1.6 HDi 75 ch|Diesel|1.6|75','1.6 HDi 90 ch|Diesel|1.6|90'),
 'Boxer':E('2.2 HDi 130 ch|Diesel|2.2|130'),
},
'Citroën':{
 'C3':E('1.2 PureTech 82 ch|Essence|1.2|82','1.4 HDi 70 ch|Diesel|1.4|70','1.6 HDi 92 ch|Diesel|1.6|92'),
 'C4':E('1.6 VTi 120 ch|Essence|1.6|120','1.6 HDi 110 ch|Diesel|1.6|110'),
 'C-Elysée':E('1.2 VTi 72 ch|Essence|1.2|72','1.6 VTi 115 ch|Essence|1.6|115','1.6 HDi 92 ch|Diesel|1.6|92'),
 'Berlingo':E('1.6 HDi 75 ch|Diesel|1.6|75','1.6 HDi 90 ch|Diesel|1.6|90'),
 'Jumpy':E('1.6 HDi 90 ch|Diesel|1.6|90','2.0 HDi 120 ch|Diesel|2.0|120'),
},
'Volkswagen':{
 'Polo':E('1.2 60 ch|Essence|1.2|60','1.4 85 ch|Essence|1.4|85','1.6 TDI 90 ch|Diesel|1.6|90'),
 'Golf 6':E('1.4 80 ch|Essence|1.4|80','1.4 TSI 122 ch|Essence|1.4|122','1.6 TDI 105 ch|Diesel|1.6|105','2.0 TDI 140 ch|Diesel|2.0|140'),
 'Golf 7':E('1.2 TSI 105 ch|Essence|1.2|105','1.4 TSI 140 ch|Essence|1.4|140','1.6 TDI 110 ch|Diesel|1.6|110','2.0 TDI 150 ch|Diesel|2.0|150'),
 'Golf 8':E('1.0 TSI 110 ch|Essence|1.0|110','1.5 TSI 150 ch|Essence|1.5|150','2.0 TDI 115 ch|Diesel|2.0|115','2.0 TDI 150 ch|Diesel|2.0|150'),
 'Passat':E('1.4 TSI 150 ch|Essence|1.4|150','2.0 TDI 150 ch|Diesel|2.0|150'),
 'Tiguan':E('1.4 TSI 150 ch|Essence|1.4|150','2.0 TDI 150 ch|Diesel|2.0|150'),
 'Caddy':E('1.6 TDI 75 ch|Diesel|1.6|75','2.0 TDI 102 ch|Diesel|2.0|102'),
 'Amarok':E('2.0 TDI 180 ch|Diesel|2.0|180'),
},
'Seat':{
 'Ibiza':E('1.2 70 ch|Essence|1.2|70','1.4 85 ch|Essence|1.4|85','1.6 TDI 90 ch|Diesel|1.6|90'),
 'Leon':E('1.2 TSI 110 ch|Essence|1.2|110','1.4 TSI 150 ch|Essence|1.4|150','1.6 TDI 115 ch|Diesel|1.6|115','2.0 TDI 150 ch|Diesel|2.0|150'),
 'Arona':E('1.0 TSI 95 ch|Essence|1.0|95','1.6 TDI 95 ch|Diesel|1.6|95'),
 'Ateca':E('1.4 TSI 150 ch|Essence|1.4|150','2.0 TDI 150 ch|Diesel|2.0|150'),
},
'Skoda':{
 'Fabia':E('1.2 70 ch|Essence|1.2|70','1.6 TDI 90 ch|Diesel|1.6|90'),
 'Octavia':E('1.4 TSI 150 ch|Essence|1.4|150','1.6 TDI 115 ch|Diesel|1.6|115','2.0 TDI 150 ch|Diesel|2.0|150'),
 'Rapid':E('1.2 TSI 90 ch|Essence|1.2|90','1.6 TDI 105 ch|Diesel|1.6|105'),
},
'Hyundai':{
 'i10':E('1.0 66 ch|Essence|1.0|66','1.2 87 ch|Essence|1.2|87'),
 'Grand i10':E('1.2 87 ch|Essence|1.2|87'),
 'Accent':E('1.4 100 ch|Essence|1.4|100','1.6 CRDi 128 ch|Diesel|1.6|128'),
 'i20':E('1.2 84 ch|Essence|1.2|84','1.4 CRDi 90 ch|Diesel|1.4|90'),
 'Elantra':E('1.6 128 ch|Essence|1.6|128','1.6 CRDi 128 ch|Diesel|1.6|128'),
 'Tucson':E('2.0 155 ch|Essence|2.0|155','2.0 CRDi 136 ch|Diesel|2.0|136'),
 'Creta':E('1.6 123 ch|Essence|1.6|123'),
 'H-1':E('2.5 CRDi 136 ch|Diesel|2.5|136'),
},
'Kia':{
 'Picanto':E('1.0 67 ch|Essence|1.0|67','1.2 85 ch|Essence|1.2|85'),
 'Rio':E('1.2 85 ch|Essence|1.2|85','1.4 CRDi 90 ch|Diesel|1.4|90'),
 'Cerato':E('1.6 128 ch|Essence|1.6|128','1.6 CRDi 128 ch|Diesel|1.6|128'),
 'Sportage':E('2.0 163 ch|Essence|2.0|163','2.0 CRDi 136 ch|Diesel|2.0|136'),
 'Sorento':E('2.4 175 ch|Essence|2.4|175','2.2 CRDi 197 ch|Diesel|2.2|197'),
},
'Toyota':{
 'Yaris':E('1.0 69 ch|Essence|1.0|69','1.3 99 ch|Essence|1.3|99','1.4 D-4D 90 ch|Diesel|1.4|90'),
 'Corolla':E('1.6 132 ch|Essence|1.6|132','1.4 D-4D 90 ch|Diesel|1.4|90'),
 'Hilux':E('2.4 D-4D 150 ch|Diesel|2.4|150','2.8 D-4D 177 ch|Diesel|2.8|177','2.5 D-4D 144 ch|Diesel|2.5|144'),
 'Land Cruiser Prado':E('3.0 D-4D 173 ch|Diesel|3.0|173','4.0 V6 282 ch|Essence|4.0|282'),
 'RAV4':E('2.0 152 ch|Essence|2.0|152','2.2 D-4D 150 ch|Diesel|2.2|150'),
},
'Nissan':{
 'Micra':E('1.2 80 ch|Essence|1.2|80'),
 'Sunny':E('1.5 99 ch|Essence|1.5|99','1.6 107 ch|Essence|1.6|107'),
 'Qashqai':E('1.6 117 ch|Essence|1.6|117','1.5 dCi 110 ch|Diesel|1.5|110'),
 'Navara':E('2.5 dCi 190 ch|Diesel|2.5|190','2.3 dCi 160 ch|Diesel|2.3|160'),
 'Juke':E('1.6 117 ch|Essence|1.6|117','1.5 dCi 110 ch|Diesel|1.5|110'),
},
'Suzuki':{
 'Alto':E('1.0 68 ch|Essence|1.0|68'),
 'Celerio':E('1.0 68 ch|Essence|1.0|68'),
 'Swift':E('1.2 90 ch|Essence|1.2|90','1.3 DDiS 75 ch|Diesel|1.3|75'),
 'Dzire':E('1.2 83 ch|Essence|1.2|83'),
 'Vitara':E('1.6 120 ch|Essence|1.6|120','1.6 DDiS 120 ch|Diesel|1.6|120'),
 'Jimny':E('1.3 85 ch|Essence|1.3|85','1.5 102 ch|Essence|1.5|102'),
},
'Chevrolet':{
 'Spark':E('1.0 68 ch|Essence|1.0|68','1.2 82 ch|Essence|1.2|82'),
 'Aveo':E('1.2 84 ch|Essence|1.2|84','1.4 101 ch|Essence|1.4|101'),
 'Sail':E('1.4 102 ch|Essence|1.4|102'),
 'Optra':E('1.6 109 ch|Essence|1.6|109'),
 'Captiva':E('2.4 167 ch|Essence|2.4|167','2.2 VCDi 184 ch|Diesel|2.2|184'),
},
'Fiat':{
 'Panda':E('1.2 69 ch|Essence|1.2|69'),
 'Punto':E('1.2 69 ch|Essence|1.2|69','1.3 Multijet 75 ch|Diesel|1.3|75'),
 'Tipo':E('1.4 95 ch|Essence|1.4|95','1.6 Multijet 120 ch|Diesel|1.6|120'),
 'Doblò':E('1.4 95 ch|Essence|1.4|95','1.3 Multijet 90 ch|Diesel|1.3|90','1.6 Multijet 105 ch|Diesel|1.6|105'),
 '500':E('1.2 69 ch|Essence|1.2|69'),
 'Fiorino':E('1.3 Multijet 80 ch|Diesel|1.3|80'),
 'Ducato':E('2.3 Multijet 130 ch|Diesel|2.3|130'),
},
'Ford':{
 'Fiesta':E('1.25 82 ch|Essence|1.25|82','1.4 TDCi 70 ch|Diesel|1.4|70'),
 'Focus':E('1.6 105 ch|Essence|1.6|105','1.6 TDCi 115 ch|Diesel|1.6|115'),
 'Ranger':E('2.2 TDCi 160 ch|Diesel|2.2|160','3.2 TDCi 200 ch|Diesel|3.2|200'),
 'Transit':E('2.2 TDCi 125 ch|Diesel|2.2|125'),
},
'Opel':{
 'Corsa':E('1.2 70 ch|Essence|1.2|70','1.3 CDTI 75 ch|Diesel|1.3|75'),
 'Astra':E('1.4 100 ch|Essence|1.4|100','1.6 CDTI 110 ch|Diesel|1.6|110'),
},
'Mercedes-Benz':{
 'Classe A':E('1.3 136 ch|Essence|1.3|136','1.5 d 116 ch|Diesel|1.5|116'),
 'Classe C':E('1.6 156 ch|Essence|1.6|156','2.1 d 170 ch|Diesel|2.1|170'),
 'Classe E':E('2.0 184 ch|Essence|2.0|184','2.1 d 194 ch|Diesel|2.1|194'),
 'Sprinter':E('2.1 CDI 143 ch|Diesel|2.1|143'),
},
'BMW':{
 'Série 1':E('1.5 136 ch|Essence|1.5|136','2.0 d 150 ch|Diesel|2.0|150'),
 'Série 3':E('2.0 184 ch|Essence|2.0|184','2.0 d 190 ch|Diesel|2.0|190'),
 'X3':E('2.0 d 190 ch|Diesel|2.0|190'),
},
'Audi':{
 'A3':E('1.4 TFSI 125 ch|Essence|1.4|125','2.0 TDI 150 ch|Diesel|2.0|150'),
 'A4':E('2.0 TFSI 190 ch|Essence|2.0|190','2.0 TDI 150 ch|Diesel|2.0|150'),
 'Q3':E('1.4 TFSI 150 ch|Essence|1.4|150','2.0 TDI 150 ch|Diesel|2.0|150'),
},
'Mitsubishi':{
 'L200':E('2.4 DI-D 154 ch|Diesel|2.4|154','2.5 DI-D 136 ch|Diesel|2.5|136'),
 'Pajero':E('3.2 DI-D 200 ch|Diesel|3.2|200'),
 'ASX':E('1.6 117 ch|Essence|1.6|117'),
},
'Chery':{
 'QQ':E('1.0 68 ch|Essence|1.0|68'),
 'Tiggo 2':E('1.5 106 ch|Essence|1.5|106'),
 'Tiggo 4 Pro':E('1.5 113 ch|Essence|1.5|113','1.5 T 147 ch|Essence|1.5|147'),
 'Tiggo 7 Pro':E('1.6 T 186 ch|Essence|1.6|186'),
 'Arrizo 5':E('1.5 116 ch|Essence|1.5|116'),
},
'Geely':{
 'GX3 Pro':E('1.5 102 ch|Essence|1.5|102'),
 'Coolray':E('1.5 T 177 ch|Essence|1.5|177'),
 'Emgrand':E('1.5 102 ch|Essence|1.5|102'),
},
'JAC':{
 'J7':E('1.5 T 150 ch|Essence|1.5|150'),
 'S3':E('1.6 113 ch|Essence|1.6|113'),
 'T8':E('2.0 T 141 ch|Diesel|2.0|141'),
},
'DFSK':{
 'Glory 580':E('1.5 T 150 ch|Essence|1.5|150'),
 'Mini Truck':E('1.3 87 ch|Essence|1.3|87'),
},
'Haval':{
 'H6':E('1.5 T 150 ch|Essence|1.5|150','2.0 T 197 ch|Essence|2.0|197'),
 'Jolion':E('1.5 T 150 ch|Essence|1.5|150'),
},
'Great Wall':{
 'Wingle 5':E('2.0 D 136 ch|Diesel|2.0|136'),
 'Wingle 7':E('2.0 D 143 ch|Diesel|2.0|143'),
 'Poer':E('2.0 D 150 ch|Diesel|2.0|150'),
},
'Fiat Professional':{},
'Isuzu':{
 'D-Max':E('2.5 D 136 ch|Diesel|2.5|136','1.9 D 163 ch|Diesel|1.9|163'),
 'NPR':E('4.8 D 150 ch|Diesel|4.8|150'),
},
'Mazda':{
 'Mazda 2':E('1.5 90 ch|Essence|1.5|90'),
 'Mazda 3':E('1.6 105 ch|Essence|1.6|105','2.0 120 ch|Essence|2.0|120'),
 'CX-5':E('2.0 165 ch|Essence|2.0|165','2.2 D 150 ch|Diesel|2.2|150'),
},
'Honda':{
 'Civic':E('1.8 140 ch|Essence|1.8|140','1.6 i-DTEC 120 ch|Diesel|1.6|120'),
 'CR-V':E('2.0 155 ch|Essence|2.0|155'),
},
'Changan':{
 'Alsvin':E('1.5 107 ch|Essence|1.5|107'),
 'CS35 Plus':E('1.6 125 ch|Essence|1.6|125'),
},
'BAIC':{
 'X35':E('1.5 116 ch|Essence|1.5|116'),
 'BJ40':E('2.0 T 218 ch|Essence|2.0|218'),
},
}
D.pop('Fiat Professional')

# Catalogue international envoyé par Luka (2026-12-12) : marques et modèles
# (voitures, utilitaires/camions/bus, motos). Fusionné avec D ci-dessus,
# sans motorisation pour les modèles nouveaux.
import csv, os, re, unicodedata
KINDS={}
def _n(s):
    # « Škoda » = « Skoda », « Mazda2 » = « Mazda 2 », « Doblò » = « Doblo ».
    s=unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode().lower()
    return re.sub(r'[^a-z0-9+]','',s)
def _merge():
    p=os.path.join(os.path.dirname(os.path.abspath(__file__)),'data','catalogue_international.csv')
    rows=list(csv.reader(open(p, encoding='utf-8')))[1:]
    for mk, md, kind in rows:
        if not mk or not md: continue
        key=next((k for k in D if _n(k)==_n(mk)), mk)
        models=D.setdefault(key, {})
        if not any(_n(m)==_n(md) for m in models):
            models[md]=[]
        KINDS.setdefault(key, [])
        if kind and kind not in KINDS[key]: KINDS[key].append(kind)
_merge()

if __name__ == '__main__':
    def q(x): return "'"+x.replace("'","\\'")+"'"
    out=["// Marques, modèles et motorisations (Algérie + catalogue international).","// Données intégrées à l'app (aucune API). Format moteur :","// « libellé|carburant|cylindrée (L)|puissance (ch) ».","// Généré par tool/car_catalog_gen.py.","","const Map<String, Map<String, List<String>>> kCarCatalog = {"]
    for mk in sorted(D, key=str.lower):
        out.append(f"  {q(mk)}: {{")
        for md in D[mk]:
            out.append(f"    {q(md)}: [{', '.join(q(e) for e in D[mk][md])}],")
        out.append("  },")
    out.append("};")
    out += ["", "/// Type(s) de véhicule par marque (catalogue international).",
            "const Map<String, String> kMakeKinds = {"]
    for mk in sorted(KINDS, key=str.lower):
        out.append(f"  {q(mk)}: {q(' / '.join(KINDS[mk]))},")
    out.append("};")
    p=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','lib','maintenance','car_catalog_dz.dart')
    open(p,'w').write('\n'.join(out)+'\n')
