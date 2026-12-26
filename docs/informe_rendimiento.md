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
