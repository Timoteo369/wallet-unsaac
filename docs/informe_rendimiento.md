# Rendimiento del Panel · D5

## Protocolo inicial del AVD · previo a la medición física

Anfitrión Arch Linux de 8 GB, AVD Pixel_4 x86_64. Para medir cuadros se
necesita Android físico en profile. El emulador en debug introduce JIT,
instrumentación y coste de virtualización. No se reportan tiempos de cuadro,
reconstrucciones observadas, cuadros lentos, capturas ni mejoras sin traza.

En Android físico registrar modelo, versión, refresco y cantidad visible de
movimientos. Ejecutar flutter run --profile -d SERIAL con una cuenta de
demostración autorizada. En DevTools Performance calentar Billetera → Panel,
grabar tres recorridos Todos → Ingresos → Egresos → Todos, desplazar las
gráficas y volver. Guardar línea temporal, duración de UI y raster, cuadros que
superen el presupuesto de refresco y repintados. En una pasada separada activar
seguimiento de reconstrucciones. Repetir con el mismo conjunto, tema, filtros,
dispositivo y condiciones después de cualquier cambio. La toma física se detalla al final. No hubo intervención para comparar optimizaciones.

## Inspección técnica

Hay constructores const y claves estables en filtros y pestañas. BlocSelector
selecciona resumen y error. El cálculo reside en DashboardCalculator y se llama
en inicialización, cambio de resumen o filtros. Las gráficas usan agregados.
La lista original con ValueKey construía todas las filas debido a shrinkWrap. Ver R-02.
El panel tiene un número fijo de tarjetas y el coste de series largas podría
concentrarse en el trazado. Medir antes de añadir RepaintBoundary, que consume
memoria, o compute, que implica preparación y transferencia de objetos.
No se introdujeron optimizaciones especulativas. Un benchmark del dominio
puede orientar el cálculo y no mide la rasterización del dispositivo.

## Reto 2 · Cálculo del panel en anfitrión

Ejecutar desde la raíz:

```bash
flutter test --no-pub --concurrency=1 -r expanded benchmark/dashboard_benchmark.dart
```

Linux x64, 8 procesadores lógicos, flutter_tester debug JIT. Un único test
secuencial. Datos sintéticos en memoria con 17 categorías, 365 fechas, mezcla
de ingresos y egresos, papelera y montos a céntimos. Referencia fija a
31/12/2026. Cinco calentamientos y 31 observaciones por método y tamaño.
Orden alternado. Stopwatch mide desde la llamada hasta obtener el resultado.
Preparación del conjunto y aserciones quedan fuera del reloj. Cada ejecución
se contrasta con una firma de indicadores, categorías, meses, cierres diarios
y comparación de egresos. p95 por rango más cercano (posición 30 de 31).

| Registros | Método | Mínimo µs | Mediana µs | p95 µs | Máximo µs |
| ---: | --- | ---: | ---: | ---: | ---: |
| 1,000 | Directo | 4947 | 5256 | 6701 | 6976 |
| 1,000 | compute | 5440 | 5959 | 6401 | 6429 |
| 10,000 | Directo | 50135 | 51991 | 55049 | 58318 |
| 10,000 | compute | 52839 | 55291 | 60441 | 65230 |

La diferencia de medianas fue +703 µs y +3300 µs respectivamente.
Incluye lanzamiento del isolate, envío, retorno y variabilidad de ejecución.
No aísla el coste de cada fase. La llamada directa tuvo menor mediana en ambas
cargas. En 1,000 registros compute obtuvo menor p95, lo que desaconseja
generalizar a todos los percentiles. En 10,000 el coste directo de unos 52 ms
justifica estudiar fluidez en hardware real. compute podría descargar el hilo
UI aunque aumente el tiempo total. Se mantiene la implementación directa
a falta de comparar ambas rutas en Android. Sin cambio de producción ni mejora
antes/después atribuida al dispositivo.

## Android físico · 26 de diciembre de 2026

El autor usó Arch Linux con 8 GB, Nubia Neo 3 GT 5G Z2465N, Android 16
API 36, ARM64, 1080 × 2392, Flutter 3.50.1, Dart 3.14.0, Profile e Impeller.
Accedió con su cuenta y los mismos 11 movimientos del emulador. Se observaron
60 Hz como referencia (16,67 ms), sin confirmar frecuencia constante.

Base: tres recorridos consecutivos Todos → Ingresos → Egresos → Todos,
desplazamiento por las gráficas, regreso arriba y retorno a Billetera.
En la segunda toma se activaron Trace widget builds, Trace layouts y
Trace paints con un recorrido distinto.

| Métrica en ms salvo indicación | Base | Seguimiento avanzado |
| --- | ---: | ---: |
| Cuadros | 1832 | 1315 |
| Duración en segundos | 49,271357 | 21,768175 |
| UI media / mediana | 1,9732 / 1,6455 | 4,5766 / 4,936 |
| Raster media / mediana | 1,5116 / 1,4245 | 1,6757 / 1,588 |
| UI P95 / máximo | 3,32945 / 51,632 | 5,677 / 90,579 |
| Raster P95 / máximo | 2,0034 / 9,320 | 2,1136 / 6,550 |
| Excesos UI / Raster | 2 / 0 | 5 / 0 |
| Latencia media / P95 / máxima | 4,01499 / 5,20045 / 56,528 | 6,79833 / 8,099 / 95,850 |
| Latencias superiores a 16,67 ms | 10 | 10 |

Duración entre inicios extremos. Se usó P95 inclusivo interpolado en ambas
series. Los P95 avanzados originales de 5,691 y 2,115 ms se reproducen
tomando el elemento en índice entero inferior de 0,95 × cantidad (base cero).
La diferencia es metodológica. Los demás valores comunicados coinciden
a la precisión indicada. La latencia elapsed se mide aparte de cada fase.

La base fue generalmente favorable: 1830/1832 (99,89 %) dentro del presupuesto
individual de UI y raster. Los cuadros 1354 y 2703 tomaron en UI/raster
32,923/4,166 y 51,632/4,390 ms respectivamente. Según la captura del 2977
ese cuadro no mostró jank, con Paint 1,7 ms y raster 1,4 ms.

Con seguimiento, los cinco picos UI fueron 468, 543, 618, 1583 y 1633.
En 1583 se verificaron UI 90,579 ms, raster 4,751 ms y latencia 95,850 ms.
DevTools indicó UI Jank Detected. Los segmentos instrumentados de Build
(0,1 ms) y Paint (0,6 ms) de la captura no explican por sí solos el pico.
La causa exacta sigue indeterminada. La métrica build del JSON abarca el
trabajo UI del cuadro, distinta del segmento Build de la línea temporal.

Raster permaneció dentro del presupuesto en ambas tomas. Rebuild Stats
requiere Debug en esta versión. Se registraron eventos de construcción,
layout y pintura, sin conteo exacto de reconstrucciones ni cuantificación
individual de repintados. El seguimiento añade sobrecarga. No se hicieron
cambios de rendimiento en producción ni una comparación antes/después.
Los 11 registros no representan 1000 ni 10000. No se enfrentaron compute
y cálculo directo en el teléfono. El benchmark Linux anterior sigue separado.

### Reproducción privada desde evidencias_sesion_09/taller

Ejecutar con Python 3 sin imprimir eventos, identificadores de usuario ni metadatos:

```python
import json, statistics as st
for stamp in ('02_14_34.888', '02_30_33.927'):
    with open('dart_devtools_2026-12-26_' + stamp + '.json') as file:
        frames = json.load(file)['performance']['flutterFrames']
    print(len(frames), (frames[-1]['startTime'] - frames[0]['startTime']) / 1e6)
    for field in ('build', 'raster', 'elapsed'):
        values = sorted(row[field] / 1000 for row in frames)
        print(field, st.mean(values), st.median(values),
              st.quantiles(values, n=100, method='inclusive')[94],
              max(values), sum(v > 16.67 for v in values))
    print(sum(max(r['build'], r['raster']) <= 16670 for r in frames))
    for r in frames:
        if r['build'] > 16670:
            print(r['number'], r['build']/1000, r['raster']/1000, r['elapsed']/1000)
```

La captura 04 se omitió para proteger el acceso a VM Service. Las capturas
05 a 10 y los dos JSON se conservan en privado.

## Contraste independiente del 27/12/2026

En Windows las medianas directa y compute fueron 31,820 y 32,247 ms para 1 000 movimientos y 514,804 y 526,736 ms para 10 000. El primer intento agotó 30 s. El límite subió a 300 s sin cambiar cargas, distribución ni repeticiones. Tanto en Linux como en Windows la mediana directa fue menor. El benchmark no mide fluidez ni garantiza que el hilo principal cumpla su presupuesto.

Nubia Neo 3 GT 5G Z2465N, Android 16 API 36 ARM64, Impeller, profile y 11 movimientos. Recuento local sobre flutterFrames de los dos JSON con percentil inclusivo interpolado en (n−1)p. Se cuenta una vez cada cuadro que excede el umbral en UI o Raster.

| Indicador | Base | Avanzada |
|---|---:|---:|
| Cuadros | 1832 | 1315 |
| P95 UI ms | 3,32945 | 5,677 |
| P95 Raster ms | 2,0034 | 2,1136 |
| Sobre 16,67 ms | 2 | 5 |
| Sobre 8,33 ms | 12 | 9 |
| Dentro de ambos límites de 8,33 ms | 99,34 % | 99,32 % |

Los JSON declaran 60 Hz. Las medianas de inicio a inicio de 8,322 y 8,321 ms son compatibles con 120 Hz durante actividad. La revisora identificó además sincronización cercana a 8,3 ms mediante decodificación interna de Perfetto. El script entregado procesa fotogramas y no reproduce ese desglose de sincronización, esperas ni fases. Los eventos BUILD disponibles no cuentan exhaustivamente reconstrucciones por widget. La frecuencia sostenida y las causas de cuadros lentos quedan indeterminadas. Recorridos e instrumentación difieren, por lo que las trazas no miden el efecto del cambio.

### R-02 · Protocolo para Android físico

En la prueba de widgets a 800 × 1600, densidad 1, con 500 movimientos sintéticos y tras pumpAndSettle se contaron los MovementTile montados incluyendo los fuera de escena. De 500 se pasó a 12 (488 menos, 97,6 %). Para medir en hardware, usar dos copias aisladas de la base y del cierre, mismo Flutter y mismo punto de entrada de demostración con InMemoryWalletRepository, movimientos de revision_cierre_test.dart, identidad simulada y Firebase desactivado. Usar el mismo teléfono, tema, orientación, frecuencia y modo profile. Calentar una vez y repetir cinco veces por versión alternando orden. Desde arriba desplazar hasta la fila 250, regresar y alternar filtros con los mismos gestos, tiempos y pausas. Exportar recorridos por separado con idéntica instrumentación, comparar P95 UI y Raster, intervalos y excesos por presupuesto. Conservar JSON solo en privado. Esta medición física queda pendiente.

### Repetición del cierre en Linux

En debug con 8 CPU lógicas y ejecución secuencial, la mediana directa frente a compute fue 7,926 frente a 9,061 ms para 1 000 y 78,299 frente a 86,950 ms para 10 000. Diferencias de 1,135 y 8,651 ms respectivamente. Se conservan por separado las series originales. El cálculo de producción sigue siendo directo.
