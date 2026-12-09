---
title: "Así se calcula, predice y sirve el desastre en Perú"
date: "08-12-2026"
image: "https://i.imgur.com/Ee22a7v.jpeg"
description: "Informe del Centro de Estudiantes de Computación Científica en contexto de crisis climática."
---

## 1. El problema

En el Perú tenemos una vasta experiencia sobre «catástrofes que abaten todo el país», y además tenemos una cierta especialización histórica en «crearlas». Solo tendríamos que recordar la cantidad de damnificados que hubo en el fenómeno de El Niño de 2017 por el pésimo despliegue de fuerzas del gobierno en su prevención (Bottger, 2018), o también podríamos revisar los miles de fallecidos que hubo en la pandemia del COVID-19 que la corrupción ayudó a arremeter (El Comercio, 2022), e incluso ahora mismo podríamos ser protagonistas del desastre del megafenómeno de El Niño. El calentamiento del océano Pacífico frente a las costas de Sudamérica en los últimos semestres ha alcanzado una intensidad crítica con temperaturas muy por encima de los valores históricos (Comisión Multisectorial Encargada del Estudio Nacional del Fenómeno «El Niño» [ENFEN], 2026). De acuerdo con Defensa Civil, este fenómeno afectará de manera directa a 1,2 millones de personas en el país (RPP, 2026), mientras que a escala global el Climate Impact Lab proyecta cientos de miles de víctimas mortales asociadas a crisis climáticas extremas.

En este texto, desde un ojo científico informático, intentaremos divulgar sobre cómo los avances de la ciencia junto a la computación científica han dado fruto a los últimos modelos de predicción para la mitigación de estas catástrofes junto a un análisis concienzudo de la realidad peruana.

## 2. ¿Quién hace qué?

La manera en que parte del Estado peruano emite alertas o dimensiona el impacto del fenómeno de El Niño es un poco entrabada, pero no muy difícil de entender. En primer lugar empiezan las consultas sensoriales con el IMARPE (Instituto del Mar del Perú) y el DHN (Dirección de Hidrografía y Navegación) capturando los datos oceanográficos (columna de agua y nivel del mar), mientras el SENAMHI registra las variables atmosféricas y vientos. Luego se empiezan a realizar los análisis y conclusiones gracias a los modelos numéricos y los índices climáticos formulados por el IGP (Instituto Geofísico del Perú) para que el comité técnico del ENFEN determine el escenario de calentamiento. Con estas proyecciones de lluvia, la ANA (Autoridad Nacional del Agua) simula el caudal de los ríos y las áreas de desborde, insumo final con el que INDECI activa los planes de contingencia y la respuesta territorial —o eso se debería—.

¿Qué nos dice la realidad actual en esta cadena? El repositorio de IMARPE nos comparte los informes técnicos del ENFEN; el último hasta la fecha de lo escrito ahora es el n.º 18 del año 12, el cual sostiene que la temperatura superficial del mar registró anomalías de +5,2 °C y con núcleos de hasta +8 °C y +9 °C frente al litoral norte y una ola de calor marina que cubre el 100 % de la franja costera evaluada.

En el ámbito predictivo, el Índice Costero El Niño (ICEN) se situó en la categoría Cálida Extraordinaria (+4,15 °C) y el modelo de inteligencia artificial del IGP (red neuronal convolucional IGP-UHM v1.0) proyectó un 99,9 % de probabilidad de que El Niño tipo E (es una de las dos principales variantes del fenómeno) alcance magnitud fuerte en enero de 2027. Con estos datos, el ENFEN estima que las condiciones cálidas extraordinarias persistirán hasta inicios de 2027 con probabilidades de entre 98 % y 65 %, alertando del peligro inminente de desborde en ríos del norte como Tumbes, Chira, Piura y La Leche, instando a las autoridades a emplear el Visor INDECI para activar inmediatamente las medidas de respuesta territorial (ENFEN, 2026).

## 3. ¿Cómo se calcula el Índice Costero El Niño?

Si tú, como estudiante de Computación Científica, entras a trabajar en los repositorios del ENFEN, lo primero que debes saber programar es el Índice Costero El Niño (ICEN).

### I. Descargar las matrices del océano

No podemos poner un termómetro en cada kilómetro del mar. Por eso usamos bases de datos globales que dividen el océano en una cuadrícula (grilla) donde cada celda es un píxel con un valor de temperatura (TSM):

**a. Producto OSTIA:** es la matriz de alta definición. Divide el mar en celdas pequeñísimas de 0,05° × 0,05° (unos 5 km). Como los satélites a veces se equivocan por las nubes, OSTIA compara el dato del satélite con el dato real de las boyas en el agua y aplica un algoritmo llamado Interpolación Óptima para corregir el error. Luego compara esa temperatura con la historia para saber cuántos grados sobran o faltan (ENFEN, 2026).

**b. Producto ERSSTv5:** es la matriz histórica larga. Tiene celdas más grandes (2° × 2°), pero reúne datos desde el año 1854 hasta hoy sumando registros de barcos antiguos (ICOADS) y flotadores modernos Argo (Huang et al., 2017). Esta es la matriz oficial que se usa para el ICEN.

### II. Calcular el índice

Para obtener el número exacto del ICEN en tu computadora, sigues cuatro reglas secuenciales (ENFEN, 2024, 2026):

**a. Recortar la matriz:** tomas el archivo global ERSSTv5 y filtras únicamente los píxeles que caen dentro de la caja frente a Perú y Ecuador, llamada Región Niño 1+2 (desde la línea ecuatorial 0° hasta 10° S, y de 90° W a 80° W). Sacas el promedio de esa caja para el mes.

**b. Restar el promedio histórico móvil:** ¿cómo sabemos si 24 °C es mucho o poco? Restándole la temperatura normal de ese mes. Pero aquí hay una trampa física: como todo el planeta se está calentando por el cambio climático, si comparamos el mar de 2026 con el mar de 1940, siempre saldría caliente. Por eso, la ventana de 30 años que usamos como «normal» se mueve cada 5 años (Huang et al., 2017). Esa resta te da la anomalía del mes (∆TSM).

**c. Aplicar media móvil de 3 meses:** un mes aislado con agua caliente puede ser una casualidad pasajera. Para confirmar un fenómeno climático, promediamos tres meses seguidos:

> ICENm = ∆TSMm−1 + ∆TSMm + ∆TSMm+1

**d. Resolver el problema del tiempo real (ICENtmp):** si hoy estamos en septiembre, todavía no existe el dato medido de octubre. ¿Esperamos un mes cruzados de brazos? No. Calculamos el ICEN temporal (ICENtmp) metiendo en la fórmula los meses que ya medimos y rellenando el mes que falta con el pronóstico de las supercomputadoras (ENFEN, 2026; Kirtman et al., 2014).

Finalmente, ordenamos todos los valores desde 1950 hasta 2023 de menor a mayor (percentiles). Si el número que calculaste supera el percentil 99, el programa etiqueta automáticamente el mes como Cálido Extraordinario (ENFEN, 2024). Hay muchos más pasos en relación a otros pasos clave, como la diferencia entre los dos tipos del Niño, la clasificación mediante los índices C y E, y el uso de machine learning, información que se detalla en los informes del ENFEN.

## 4. La contradicción

Al revisar la gran cantidad de documentación y mecanismos que hay en el aparato estatal para analizar y predecir anomalías que pueden afectar al territorio, podemos llegar a la conclusión que el Perú no sufre desastres porque le falte ciencia (por lo menos en este caso) o capacidad de medios de análisis —incluso tenemos científicos peruanos que descubrieron la separación matemática de los índices del Niño y redes neuronales competentes capaces de acertar al 99,9 % la llegada de eventos fuertes (ENFEN, 2026; Rivera Tello et al., 2023; Takahashi & Dewitte, 2015; Takahashi et al., 2011)—.

¿Por qué, entonces, a pesar de que desde octubre los modelos matemáticos predicen que los ríos se desbordarán en enero, invariablemente terminamos en la misma catástrofe de siempre?

La respuesta superficial de la mayoría de peruanos suele culpar a la «ineficiencia de las autoridades» o exigir inmediatamente «¡que intervenga el Estado!». Sin embargo, nosotros como futuros científicos, así como dentro del estudio químico de un lago, llegamos a un nivel de abstracción donde especificamos la composición del agua desprendiendo el hidrógeno y oxígeno (H2O) y cómo este sistema interactúa con el derramamiento de metales pesados (Pb, Hg, etc.), podemos aplicar el mismo rigor científico al terreno social, descubriendo que existen contradicciones y la principal de ellas no se encuentra en el error de las gestiones estatales, sino en el metabolismo mismo de la economía peruana.

Una defensa ribereña, un canal de drenaje, o un puente constituyen trabajo muerto (capital constante): esfuerzo humano cristalizado cuya función es proteger la vida de las generaciones presentes. Conservar racionalmente ese trabajo muerto —descolmatar un cauce cada año con bajo presupuesto o reforestar las cabeceras de cuenca esperando décadas para ver resultados— exige un mantenimiento lento y continuo que no rinde grandes ganancias al quien da el servicio. Por el contrario, a la dinámica económica actual le resulta un negocio redondo permitir que el furor del agua aniquile ese trabajo muerto para poder inyectar de golpe enormes ciclos de trabajo vivo financiados por el presupuesto estatal (el cual verdaderamente nadie se siente culpable de su despilfarro). Destruir lo construido permite movilizar licitaciones multimillonarias, alquilar maquinaria pesada con sobreprecio y mover toneladas de tierra de aquí para allá y de allá para acá.

Para nosotros, los estudiantes de Computación Científica, comprender esta contradicción entre la defensa civil y la economía destruye cualquier ilusión tecnocrática. Somos conscientes de que nuestra tarea es dominar la matemática con la informática más avanzada para que las predicciones sean cada vez más exactas, rápidas y abiertas al pueblo; pero la realidad peruana nos da a entender que ni el supercomputador más potente ni la red neuronal mejor entrenada bastarán para salvar las vidas de las clases mas vulnerables mientras la conservación del territorio siga subordinada a una estructura económica que hace su agosto sobre los escombros.

---

## Referencias

- **Bottger, I.** (2018, 10 de abril). *Lecciones aprendidas tras fenómeno de El Niño costero* [declaraciones recogidas por RPP Noticias; replicado por ENFEN]. ENFEN. https://enfen.imarpe.gob.pe/2018/04/10/lecciones-aprendidas-tras-fenomeno-de-el-nino-costero/
- **Comisión Multisectorial Encargada del Estudio Nacional del Fenómeno «El Niño» (ENFEN).** (2024). *Definición operacional de los eventos El Niño costero y La Niña costera en el Perú* (Nota Técnica ENFEN 01-2024). Instituto del Mar del Perú. https://enfen.imarpe.gob.pe/download/nota-tecnica-enfen-01-2024-definicion-operacional-de-los-eventos-el-nino-costero-y-la-nina-costera-en-el-peru/
- **Comisión Multisectorial Encargada del Estudio Nacional del Fenómeno «El Niño» (ENFEN).** (2026). *Informe Técnico ENFEN: Diagnóstico climático y previsión de El Niño-Oscilación del Sur en el Perú al 13 de octubre del 2026* (Año 12, N.º 18). Instituto del Mar del Perú. https://enfen.imarpe.gob.pe/
- **El Comercio.** (2022, 12 de junio). *Corrupción en pleno estado de emergencia: Fiscalía investiga más de 2.122 casos asociados a la pandemia | INFORME*. https://elcomercio.pe/peru/fiscalia-investiga-mas-de-2122-casos-de-corrupcion-asociados-a-la-pandemia-informe-covid-19-ministerio-publico-contraloria-defensoria-ecdata-noticia/
- **Huang, B., Thorne, P. W., Banzon, V. F., Boyer, T., Chepurin, G., Lawrimore, J. H., Menne, M. J., Smith, T. M., Vose, R. S., & Zhang, H.-M.** (2017). Extended Reconstructed Sea Surface Temperature, Version 5 (ERSSTv5): Upgrades, validations, and intercomparisons. *Journal of Climate, 30*(20), 8179–8205. https://doi.org/10.1175/JCLI-D-16-0836.1
- **Kirtman, B. P., Min, D., Infanti, J. M., Kinter, J. L., III, Paolino, D. A., Zhang, Q., van den Dool, H., Saha, S., Mendez, M. P., Becker, E., Peng, P., Tripp, P., Huang, J., DeWitt, D. G., Tippett, M. K., Barnston, A. G., Li, S., Rosati, A., Schubert, S. D., … Wood, E. F.** (2014). The North American Multimodel Ensemble: Phase-1 seasonal-to-interannual prediction; Phase-2 toward developing intraseasonal prediction. *Bulletin of the American Meteorological Society, 95*(4), 585–601. https://doi.org/10.1175/BAMS-D-12-00050.1
- **Rivera Tello, G. A., Takahashi, K., & Karamperidou, C.** (2023). Explained predictions of strong eastern Pacific El Niño events using deep learning. *Scientific Reports, 13*, Artículo 21150. https://doi.org/10.1038/s41598-023-45739-3
- **RPP Noticias.** (2026, 26 de agosto). *Indeci estima que 1.2 millones de peruanos serán afectados si Fenómeno El Niño alcanza una intensidad extraordinaria*. https://rpp.pe/peru/actualidad/fenomeno-el-nino-indeci-estima-que-12-millones-de-peruanos-seran-afectados-si-alcanza-una-intensidad-extraordinaria-noticia-1703914
- **Takahashi, K., & Dewitte, B.** (2015). Física de El Niño extraordinario. *Boletín Técnico «Generación de modelos climáticos para el pronóstico de la ocurrencia del Fenómeno El Niño», 2*(4), 4–8. Instituto Geofísico del Perú.
- **Takahashi, K., Montecinos, A., Goubanova, K., & Dewitte, B.** (2011). ENSO regimes: Reinterpreting the canonical and Modoki El Niño. *Geophysical Research Letters, 38*(10), Artículo L10704. https://doi.org/10.1029/2011GL047364