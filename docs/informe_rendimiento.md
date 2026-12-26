# Rendimiento del Panel · D5

## Alcance y protocolo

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
dispositivo y condiciones después de cualquier cambio. Estas mediciones y la
comparación visual siguen pendientes.

## Inspección técnica

Hay constructores const y claves estables en filtros y pestañas. BlocSelector
selecciona resumen y error. El cálculo reside en DashboardCalculator y se llama
en inicialización, cambio de resumen o filtros. Las gráficas usan agregados.
ListView.builder y ValueKey son pertinentes para filas repetidas con identidad.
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
hasta medir cuadros en Android profile. Sin cambio de producción ni mejora
antes/después atribuida al dispositivo.
