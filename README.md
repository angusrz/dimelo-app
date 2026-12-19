# Dímelo

App de Mac (barra de menú) para dictar por voz en cualquier ventana y juntar lo dictado en una lista numerada, lista para pegar en Claude Code.

- **Botón flotante** (opcional): clic para grabar, clic para parar (ahí se abre el texto). Se arrastra a donde quieras; clic derecho abre el menú.
- **⌘⇧D**: grabar o parar desde el teclado.
- La ventana se agranda arrastrando bordes o esquinas. Minimizarla o cerrarla solo la esconde (si estás grabando, sigue); el ícono del Dock la vuelve a abrir.
- El botón flotante es opcional (casilla en la ventana).

Instalar: `./build.sh --instalar` (necesita las Command Line Tools). La primera vez pide permiso de micrófono y de reconocimiento de voz.

El reconocimiento corre en la Mac si el idioma lo permite; el menú tiene la opción de usar los servidores de Apple (más preciso).
