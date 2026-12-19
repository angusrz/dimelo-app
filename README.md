# Dímelo

App de Mac (barra de menú) para dictar por voz en cualquier ventana y juntar lo dictado en una lista numerada, lista para pegar en Claude Code.

- **Botón flotante**: clic para grabar, clic para parar (ahí se abre el texto). Se arrastra a donde quieras; clic derecho abre el menú.
- **Option + Espacio**: grabar o parar desde el teclado.
- La lista guarda el historial; el botón − la minimiza y queda solo el botón flotante.

Instalar: `./build.sh --instalar` (necesita las Command Line Tools). La primera vez pide permiso de micrófono y de reconocimiento de voz.

El reconocimiento corre en la Mac si el idioma lo permite; el menú tiene la opción de usar los servidores de Apple (más preciso).
