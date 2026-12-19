# Dímelo

App de Mac (barra de menú) para dictar por voz en cualquier ventana y juntar lo dictado en una lista numerada, lista para pegar en Claude Code.

- **Ventana**: casi todo es texto; abajo, el micrófono, copiar todo y borrar. Se agranda arrastrando bordes o esquinas.
- **Micrófono flotante**: aparece cuando la ventana está minimizada o cerrada. Clic para grabar o parar (al parar vuelve el texto); se arrastra; clic derecho abre el menú.
- **⌘⇧D**: grabar o parar desde el teclado.

Instalar: `./build.sh --instalar` (necesita las Command Line Tools). La primera vez pide permiso de micrófono y de reconocimiento de voz.

Por defecto usa los servidores de Apple (más preciso; el audio viaja a Apple). Se puede apagar en el menú de la barra.
