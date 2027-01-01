# Skydive Bridge en español

[English](../README.md) · [日本語](ja.md) · [简体中文](zh.md) · [한국어](ko.md)

Esta integración independiente permite que Codex envíe una tarea a Skydive en el Mac y reciba un informe en JSON. Es experimental y no añade una interfaz gráfica. Skydive controla el escritorio visible.

![Codex CLI y reproducción de la partida (43 s)](../.github/media/starhop-codex.gif)

[Codex CLI y reproducción de la partida (43 s)](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop-codex.mp4) · [Ejecución original (32 s)](https://github.com/ta-061/skydive-bridge/releases/download/v0.2.0/starhop.mp4)

Tras escribir la petición en Codex CLI a la derecha, se reproduce a la izquierda una grabación anterior de Skydive recogiendo tres estrellas. Codex vuelve a leer los 300 puntos del Worker local y comprueba el ZIP original. El vídeo de 32 segundos muestra el envío de la petición y la partida en directo.

## Instalar desde Codex

> Instala https://github.com/ta-061/skydive-bridge en Codex siguiendo INSTALL.md. Conserva las instalaciones existentes. Comprueba la configuración sin abrir Skydive ni enviar tareas.

[INSTALL.md](../INSTALL.md) · [Demo](../examples/QuoteLab)

## Prueba sin enviar una tarea

En macOS 26 o posterior, con Xcode o las herramientas de línea de comandos de Apple, abre la carpeta del proyecto y ejecuta los siguientes comandos.

```sh
./tests/run.sh
SKYDIVE_LANG=es skills/skydive-bridge/scripts/bridge preview <<'TASK'
En Calculadora, suma 246 y 137. Informa solo del resultado. No uses otras aplicaciones.
TASK
```

La primera ejecución compila el código Swift. La vista previa muestra las instrucciones sin abrir Skydive ni consultar la base de datos.

## Instalación y uso

Ejecuta `./install.sh`. La ruta habitual es `~/.codex/skills/skydive-bridge`. El instalador conserva las instalaciones existentes. Abre una conversación nueva en Codex y pide lo siguiente.

> Usa $skydive-bridge para comprobar si Skydive está listo. No abras la aplicación.

Para usarlo en vivo, [configura Skydive](https://help.openai.com/en/articles/20001745-using-skydive-on-mac-and-windows), revisa el permiso de accesibilidad de la aplicación anfitriona y abre el campo de texto. Oculta las ventanas privadas, revisa el micrófono y supervisa la tarea. Puede consumir tu cuota. Esta versión del código fuente intenta cerrar Skydive tras el informe si es la misma sesión, está inactiva y no hay otro trabajo ni borradores. Usa `--keep-open` para mantenerla abierta. Una pausa breve del puntero no reenvía la tarea.

> Usa $skydive-bridge para sumar 246 y 137 en Calculadora. Deja el resultado visible y usa solo Calculadora.

En la carpeta de la habilidad, ejecuta `scripts/bridge status` para comprobar el estado. `run` envía una sola línea por la entrada estándar (máximo 800 unidades UTF-16). `run --launch` permite abrir la aplicación. Si recibes `reported`, comprueba que el resultado visible sea 383. Si hay dudas, usa `resume ID` con tu propio identificador sin reenviar la tarea. Usa `release ID --reviewed` solo después de confirmar que la operación se detuvo y revisar sus efectos. No cancela la operación.

Los mensajes y las instrucciones de respuesta admiten cinco idiomas. Las etiquetas de la interfaz y el envío real están pendientes de verificación en cada idioma. El formato interno de la base de datos puede cambiar. Consulta las [precauciones](../SECURITY.md).
