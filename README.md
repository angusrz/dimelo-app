# Dímelo

App de Mac (barra de menú) para dictar por voz en cualquier ventana y juntar lo dictado en notas que se copian como texto limpio para pegar en Claude Code.

- **Ventana**: casi todo es texto; abajo, el micrófono, copiar todo y borrar. Se agranda arrastrando bordes o esquinas.
- **Micrófono flotante**: aparece cuando la ventana está minimizada o cerrada. Clic para grabar (se abre el texto) o parar; se arrastra; clic derecho abre el menú.
- **⌘⇧D**: grabar o parar desde el teclado.

Instalar: `./build.sh --instalar` (necesita las Command Line Tools). La primera vez pide permiso de micrófono y de reconocimiento de voz.

Por defecto usa los servidores de Apple (más preciso; el audio viaja a Apple). Se puede apagar en el menú de la barra.

**Más precisión (opcional):** en el menú de la barra, "Clave de Groq (Whisper)…". Con una clave cargada, al parar cada grabación el audio se envía a Groq y `whisper-large-v3` reescribe el texto. Sin clave, o si falla, queda el texto de Apple.
