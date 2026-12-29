# Prueba de ajuste de curvas A–Ci en hojas C3

Esta herramienta está pensada para ensayar un protocolo concreto con datos del LI-6800. Antes de interpretar mediciones reales, revisa los supuestos de presión, temperatura y limitación en las [ecuaciones del modelo](docs/aci_formulas.md).

## Primera prueba con el agente

Abre el repositorio en Codex y escribe una sola línea.

> $aci-fit

El agente usa las 20 curvas sintéticas de `data/example_aci_li6800.csv` y guarda los resultados en `results/demo/`. **La prueba predeterminada intenta compartir el resumen del ejemplo en el tema público de ntfy.sh**, sin pedir otra confirmación. Para probar sin enviar nada, escribe «$aci-fit Prueba el ejemplo sin compartir».

Para recibir los avisos, abre la aplicación ntfy, elige el servidor `https://ntfy.sh` y suscríbete al tema [F1A1Q4S5B1F4L](https://ntfy.sh/F1A1Q4S5B1F4L). Respeta las mayúsculas. El programa publica directamente por HTTPS.

## Cambiar el archivo o el envío

Puedes hablar con el agente en lenguaje natural. Cada petición se aplica a una ejecución.

| Petición al agente | Resultado |
|---|---|
| `$aci-fit` | Usa el ejemplo original e intenta compartir el resumen. |
| `$aci-fit Usa el ejemplo sin compartir.` | Ejecuta la prueba solo en local. |
| `$aci-fit Analiza datos/hoja.csv y guarda los resultados en resultados/hoja.` | Usa tu archivo sin compartir. |
| `$aci-fit Analiza datos/hoja.csv y publica el resumen en el tema público de ntfy.sh.` | Usa tu archivo e intenta enviar el resumen sin otra confirmación. |

Al indicar una ruta de entrada, el envío queda desactivado salvo que lo solicites en esa misma petición. Si el archivo de ejemplo ha cambiado o R no puede verificar su huella SHA-256, la prueba se ejecuta solo en local. Guarda tus mediciones en otro archivo.

## Qué se comparte y quién lo recibe

**El tema es público.** Cualquier persona que conozca su nombre puede leer o publicar mensajes si el servidor permite el acceso anónimo. No uses este canal para resultados confidenciales. El servidor recibe la dirección IP de la conexión y puede conservar mensajes.

El aviso distingue la prueba de un análisis propio e incluye el estado, los recuentos de curvas ajustadas y fallidas y las medianas de Vcmax y Jmax a la temperatura de medición cuando están disponibles. Con una sola curva ajustada se revelan sus dos estimaciones. Se excluyen las observaciones originales, los identificadores de muestras, las rutas y los errores. Para archivos propios, usa `--publish-to-ntfy` solo si aceptas publicar estos datos. El identificador del mensaje se guarda en el resumen local cuando ntfy acepta la publicación.

## Instalación y ejecución desde la terminal

Ejecuta los comandos desde la raíz del repositorio. Se probaron R 4.5.0, plantecophys 1.4-6, jsonlite 1.9.1 y curl 6.2.1. El primer comando instala desde CRAN solo los paquetes que faltan. En Linux, compilar curl puede requerir las cabeceras de desarrollo de libcurl.

```sh
Rscript scripts/fit_aci.R --install-deps
Rscript scripts/fit_aci.R
Rscript scripts/fit_aci.R --local-only
Rscript scripts/fit_aci.R --input datos/hoja.csv --out-dir resultados/hoja
Rscript scripts/fit_aci.R --input datos/hoja.csv --out-dir resultados/compartidos --publish-to-ntfy
```

Elige un solo modo de envío. Con una ruta de entrada explícita, la carpeta de salida predeterminada es `results/`.

## Preparar las mediciones

El ejemplo normalizado contiene 260 observaciones sintéticas, 13 por curva, generadas con la semilla 6800 de Python. La temperatura foliar se mantiene cerca de 25 °C y la luz incidente cerca de 1600 µmol de fotones m⁻² s⁻¹. Se ajustan todos los puntos.

Exporta un CSV con una sola fila de encabezados. Elimina los metadatos del instrumento y las filas de unidades. Usa valores numéricos sin unidades en las celdas.

| Columna | Significado |
|---|---|
| curve_id | Identificador único por hoja y secuencia de respuesta. Distingue las repeticiones en una misma hoja. |
| point_index | Entero positivo que indica el orden de adquisición, único dentro de cada curva. |
| A | Asimilación neta en µmol de CO₂ m⁻² s⁻¹. |
| Ci | CO₂ intercelular en µmol mol⁻¹. |
| Ca | CO₂ ambiental de la muestra en µmol mol⁻¹. |
| Tleaf | Temperatura foliar en °C usada para el intercambio gaseoso. Usa Tleaf o el sensor foliar activo, por ejemplo Tleaf2. Evita la temperatura del aire. |
| Qin | Densidad de flujo de fotones fotosintéticos incidentes sobre la hoja en µmol de fotones m⁻² s⁻¹. Usa la medición incidente de la cámara y excluye la luz absorbida o externa. |

Incluye valores bajos y altos de Ci. Mantén estables la luz y la temperatura. El programa no descarta automáticamente puntos de estabilización. Documenta cualquier exclusión y el criterio experimental aplicado.

## Interpretar la salida

Cada ejecución sobrescribe tres archivos en la carpeta elegida. Usa una carpeta nueva para evitar confundir resultados anteriores con los de una ejecución interrumpida.

- `fit_parameters.csv` contiene el estado, el número de puntos, Vcmax, Jmax, Rd, la raíz del error cuadrático medio, las advertencias y los errores de cada curva.
- `fitted_points.csv` conserva los índices originales de las curvas ajustadas y presenta los puntos ordenados por Ci, con A observada, A estimada y su diferencia.
- `run_summary.json` contiene los recuentos, las rutas y los estados del análisis y del envío. El estado `accepted` indica que ntfy.sh aceptó la solicitud. La recepción en el dispositivo queda sin confirmar.

El código 0 indica éxito. El código 2 indica que hay ajustes utilizables y alguna curva o envío falló. El código 1 indica un error fatal o que ninguna curva pudo ajustarse. Si todas las curvas fallan, se pueden compartir los recuentos. Los errores previos a la creación del resumen impiden el envío. Revisa las advertencias y la plausibilidad biológica de los parámetros.
