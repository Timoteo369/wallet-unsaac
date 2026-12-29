# Wallet UNSAAC · ¿Cuánto queda después de gastar?

**Problema y usuario.** Un estudiante que recibe ingresos ocasionales y paga transporte y alimentación necesita explicar el saldo de un período sin exponer su historial al mostrar el teléfono.

**Solución.** Registrar entradas y salidas, filtrar por período y categoría y recuperar eliminaciones. Una tarjeta de clima para Cusco complementa el panel de gastos.

**Ejemplo sintético para ilustrar en la exposición.** Un ingreso de 100 y un gasto de 35 suman 135 en actividad y dejan 65 de saldo. Representar los dos importes con barras por categoría y colocar el saldo por separado. Usar una captura propia de DEV cuando se obtenga.

**Arquitectura.** Flutter → eventos BLoC → contrato de repositorio → memoria DEV o Firebase Auth y Firestore PROD → estados visibles. El clima usa HTTP con caché. El Panel agrega en céntimos.

**Evidencia.** Comparar 500 filas iniciales frente a 12 en el ensayo de widgets con datos sintéticos. La diferencia del 97,6 % mide construcción inicial y no demuestra un aumento de FPS. Mostrar el resultado de cobertura del cierre y la verificación de firma del bundle.

**Límite.** La publicación en Play sigue pendiente. El prototipo local requiere que el docente acepte esta modalidad.

![QR al repositorio](repositorio.png)

[Repositorio](https://github.com/Timoteo369/wallet-unsaac) · Seleccionar la rama sesion-10-cierre. Comprobar el QR desde el tamaño de impresión definitivo antes de entregar.
