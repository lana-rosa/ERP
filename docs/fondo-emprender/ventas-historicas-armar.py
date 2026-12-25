import openpyxl
from openpyxl.styles import Font, PatternFill, Alignment
ferias = [  # (nombre, fecha conocida o '', pistas, lista de precios vendidos en miles)
 ("Feria Agropecuarias", "", "", [16,35,35,35,33,69,37,33,37,25,55,37,37,37,16]),
 ("Feria Jurídicas", "", "", [16,35,33,33,33.001,20,18,27,16,16,10]),
 ("Pácora", "", "", [33,42,18,18,15,8,50]),
 ("Universidad Católica", "", "", [18,20,39,20,60,15,38,38]),
 ("Agropecuarias 6-8 mayo", "", "la hoja dice 6-8 de mayo, sin año", [22,18,38,16,16,27,25,25,38,48,38,42,18,8,18,16]),
 ("Feria Luis Amigó", "", "", [16,20]),
 ("Feria Barrio Amigo", "", "", [30,30,30,20,25,38,20,5,5]),
 ("Feria Santa Inés", "", "", [12,12,12,20,20,10,10,10,10,10,42,75,30,33,38,38,10,85,50,38,38,38,38,20,10,10,10,10,10,10,20,10,10,33,20,20,10,42,22,38]),
 ("Festival Abuela Montañita", "", "", [10,42,38,33,33,30,120,42,20,38,25,110,38,38,20,25,9]),
 ("Centro Comercial Sancancio", "", "", [10,42,38,42,38,10,10,38,35,35]),
 ("Día de la familia Normal de Manizales", "", "", [10,20,20,38,50,15,15,60,38,40,38,12,12,33,38,38,10,12,12,12,10,10,10,10]),
 ("Mujeres Reales Expoferias", "", "", [30,42,38,70,38,10,10,10,10,10,15,10,10,10,10,10,10,38,15,15,10,10,42]),
 ("Universidad de Caldas, sede central", "", "", [15,15]+[12]*8+[42,75,10,15,70,30]+[10]*7+[20,70,20,15,38,38,38]),
 ("Festival Granadino", "", "", [15,20,20]+[10]*11+[70,38,75,75,38,33,33,33,10,25,27,38,80,75,75,20,30,30,38,38,40,50,42,15,15,15,15,33,33,33,42,10,10,10,75,100,20,42]),
 ("Universidad de Caldas", "", "", [10,60,10,10,10,10,10,33,20,10,10,10,15,15,10,20,50,10,10,20,50,70]),
 ("Feria de emprendimientos Colegio Nuevo Gimnasio", "", "", [15,33,10,20,20,15,10,38,10,10,10]),
 ("Día de la familia Consolata", "", "", [75,10,10,15,35,15,10,5,20,10,75,10,10,10,10,10,10,10,10,15,38,20,10,10,10,10,10,15,15,20,20,20,15,15,38,25,15]),
 ("Boulevar Empresarial San Rafael", "", "", [38,31.5,12,38,10,10,9.5,15,35,30,75,25,14.25,10,12,10,20,10,10,42]),
 ("Evas Plaza Bolívar", "", "", [15,75,15,15,42,30,12,15,12,8,38,75,12]),
 ("Sello Rosa Villamaría", "", "", [38,25,35,10,12,10,10,10,15,15]),
 ("Feria U. Caldas central", "", "", [20,10,15,10,12,10,35,15,10]),
 ("Festival de Adviento Abuela Montañita", "", "", [60,10,10,15,10,38,70,75,10,25]),
 ("Feria Agropecuarias 1-2 dic", "", "la hoja dice 1-2 de diciembre, sin año", [10,10,35]),
 ("Pácora dic", "", "la hoja dice diciembre, sin año", [42,10,10,10,38,10,10]),
 ("Abuela Montañita", "", "", [6]*9+[38,6,6,6,12,18,35,70,12,12,18,9,10.8,22,50]),
 ("Santa Inés", "2026-06-07", "", [60,35,42,38,38,35,38,40,85,18,12,12,12,12]+[14]*8+[12]*5+[14,14,14,37,37,70,15,12]),
 ("Feria Jaime Duque", "2026-10-18", "", [14]*5+[12]*4+[14,12,18,18,18,65,35,20,85,25,38,35,12]+[14]*5+[12]*4+[14,85,30,85,38,70,25,25]),
 ("Feria Ravasco", "2026-10-19", "", [12,12,12,14,14]+[12]*7+[30,65,11,10,12,14,14,16,12,12,12,14,14,14,14,25,12,12,15,12,12,8,25,70,38]),
 ("Feria Gemelli", "2026-10-25", "", [42,18,20,25,95,12,14,14,14,12,12,12,12]),
]
ped_nom = ["gato","cerdo","conejo grande","conejo grande","guarda llaves snoopy Fredy","maceta de conejo","totoro","personalizados daniela","deadpool","principito + zorro","maceta de tigre","michel jackson","personalizado de jenny","perro fernando","snoopy","perro personalizado","personalizado salome + gato","mascota del once caldas","ramo tulipán Deadpool","totoro colompro","merida","cuy con flor roja","muñeca personalizada","separador de perro","ingeniero personalizado","caballo","mini ramo rosa azul"]
ped_pre = [33,33,69,69,25,42,50,90,120,90,42,110,130,80,40,60,75,35,35,39.48,85,60,70,35,85,70,20]
n2 = """pollito peluche|luffy|zoro|coraline|ramo|margarita|pareja de personalizados|gato|mono blanco|stich|enfermera|pollito peluche|carbon estrellas|ballena|ballena|llavero de stich|principito + zorro|sol y luna|luffy|zoro|mafalda|hello kitty|ingeniero de sistemas|policía|botijas|compirás|ace one piece|bajista|gorro lobo|ramo|2 tortugas|conejo grande|chimoltrufia|personalizada|personalizado|abuela personalizada|abuela personalizada|cabeza de reparacion|llavero de batman|alicia|conejo|china|stich|demogorgon|snoopy violín|rosita fresita|aretes sapo|howl|sophie|ramo mery|ikran|cristian|alejandro cristian|secretaria|personalizado olguita|asenet|montes|llavero pollito|llavero fresa|ramo tapete|pochita|18 ballenas|conejo de apego|conejo de apego|futbolista|mario mendoza|barranquillo|abuela|35 flores|10 flores|petro personalizado|personalizado|llavero gato|garfield|llama|oso panda|kitty batman|6 rosas|4 rosas|naruto|3 barranquillo|2 barranquillo|barranquillo|personalizado|personalizado|maceta de tigre|9 tulipanes|2 corazones|4 girasoles|rosas|llavero girasol|llavero margarita|llavero girasol mini|personalizada|personalizado|personalizado|2 ballenas|16 ballenas|3 ballenas|peluche spiderman|6 ballenas|8 ballenas|personalizado Betty|pascal|llavero luffy|llavero luffy|luffy|luffy|lambie peluche|personalizado 15cm|girasol|topollillo|topollillo mini|hazel|colibrí|lapiz|manzana|goku|personalizado 10cm|personalizado 10cm|mono|tortola|pollito peluche""".split("|")
p2 = [33,70,70,90,60,15,130,40,100,20,75,35,20,10,10,28,140,30,60,60,35,35,80,87,65,65,65,100,60,65,40,75,65,80,80,90,90,35,25,140,40,120,54,54,36,72.5,31.5,89,89,50,75,70,70,80,80,80,75,16,16,160,20,144,75,75,85,85,75,85,350,100,85,85,15,15,85,70,95,60,40,120,36,24,12,85,77,65,118.8,31.2,60,13.8,10.8,10.8,9,110,85,85,30,240,45,75,90,120,85,25,35,35,75,75,100,81,15,65,35,195,25,25,12,25,65,65,38]
n2 = n2[:len(p2)]  # las 2 últimas filas (tortola, pollito peluche) no tienen precio ni «vendido»
print(len(n2), len(p2))
assert len(n2)==len(p2)
ped = list(zip(ped_nom+n2, ped_pre+p2))
assert sum(ferias[0][3])==537  # coincide con «TOTAL VENTA» de la hoja
COLS=['fecha','canal','cliente','concepto','cantidad','valor','iva','medio_pago','numero_documento','cuenta_ingreso','contrapartida','enlace']
wb=openpyxl.Workbook(); ws=wb.active; ws.title='Ventas'
ws.append(COLS); amarillo=PatternFill('solid',fgColor='FFF2CC')
tot_f=0
for n,f,pista,l in ferias:
    v=round(sum(l)*1000); tot_f+=v
    ws.append([f,'feria','',f'Ventas en {n} ({len(l)} piezas)',len(l),v,'','efectivo','','4120','',''])
    if not f: ws.cell(ws.max_row,1).fill=amarillo
tot_p=0
for i,(n,p) in enumerate(ped,1):
    v=round(p*1000); tot_p+=v
    ws.append(['','redes','',f'Pedido: {n}',1,v,'','','','4120','',''])
    ws.cell(ws.max_row,1).fill=amarillo
for c in ws[1]: c.font=Font(bold=True)
ws.column_dimensions['A'].width=12; ws.column_dimensions['D'].width=52; ws.column_dimensions['F'].width=12
r=wb.create_sheet('Revisión')
filas=[['Revisión del Excel «FINANZAS Lana Rosa Crochet» (hecha por Claude, 26-dic-2026)'],[],
['Hoja','¿Sirve?','Para qué','Qué falta'],
['FERIAS','Sí, para ventas','Cada feria lista lo que se llevó; las filas con «VENDIDO = SI» son ventas. Va 1 fila por feria en la hoja Ventas.','La fecha de cada feria (solo 4 la tienen). En amarillo las que faltan.'],
['PEDIDOS','Sí, para ventas','Todos los pedidos están marcados como vendidos. 1 fila por pedido (canal «redes», hay que confirmarlo).','Fecha de cada pedido (ninguno la tiene) y, si se sabe, el cliente y cómo pagó.'],
['Hoja Feria','No','Es la planeación de la feria Jaime Duque (precios y cantidades); las ventas de esa feria ya están en FERIAS.',''],
['inventario 17/10/26, Inventario 23-08-26, Inventario, DISPONIBLES','No para esta carga','Son listas de piezas y costos. Podrían servir para el inventario inicial (pregunta para Ana Marcela).',''],
['Compras y gastos','NO HAY','El Excel no tiene compras ni gastos: no hay proveedores, facturas, fechas ni valores pagados. Solo calcula el costo de los materiales por pieza (gramos × precio de la lana).','Para la plantilla de compras y gastos hacen falta las facturas, recibos o extractos de cada compra (fecha, proveedor, valor).'],
[],['Totales'],['Ventas en ferias',tot_f],['Ventas por pedidos',tot_p],['Total',tot_f+tot_p],
[],['Cuentas'],['Ingreso','4120 (amigurumis fabricados), el que trae la plantilla por defecto'],['Contrapartida','vacío = 1105 Caja (efectivo), regla para todo lo anterior al 30-nov-2026'],
[],['Cosas por revisar'],
['1','Feria Agropecuarias: la suma da $537.000, igual al «TOTAL VENTA» de la hoja (sirve como prueba de que la lectura está bien).'],
['2','En algunas filas de ferias con cantidad mayor a 1 (p. ej. «2 pulpo con gafas») no se sabe si el precio es por unidad o por todas; se tomó el precio tal como está.'],
['3','Las ferias de octubre de 2026 (Jaime Duque, Ravasco, Gemelli) pueden estar ya en la caja del ERP: el ERP avisa si encuentra ventas del mismo día y valor.'],
['4','Las ferias van en el orden de la hoja; «6-8 mayo», «1-2 dic» y «Pácora dic» no dicen el año.'],
['5','La carga histórica del ERP solo acepta fechas entre el 1-ene-2025 y el 30-nov-2026.'],
[],['Preguntas para Ana Marcela'],
['1','¿Desde qué fecha se cuentan las ventas como de la empresa (inscripción del RUT o matrícula mercantil)? Lo anterior podría ser de Sara como persona.'],
['2','¿Se carga una fila por feria con el total, o hace falta el detalle por pieza?'],
['3','¿Todo va a 4120 o los ramos, llaveros y separadores van a otra cuenta?'],
['4','Costo de ventas de estas ventas: ¿se calcula con el costo de materiales que trae el Excel o se deja sin costo?'],
['5','¿Se usa algún inventario del Excel como inventario inicial?'],
]
for f in filas: r.append(f)
r.column_dimensions['A'].width=30; r.column_dimensions['B'].width=60; r.column_dimensions['C'].width=70; r.column_dimensions['D'].width=60
for row in r.iter_rows():
    for c in row: c.alignment=Alignment(wrap_text=True, vertical='top')
wb.save('/home/user/WEB/../erp/docs/fondo-emprender/ventas-historicas-desde-excel-finanzas.xlsx')
print('ferias',len(ferias),tot_f,'pedidos',len(ped),tot_p,'total',tot_f+tot_p)
for n,f,_,l in ferias: print(n, f, len(l), round(sum(l)*1000))
