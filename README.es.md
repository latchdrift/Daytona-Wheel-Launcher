# Daytona Wheel Launcher

Un lanzador pequeño para el emulador de Sega Model 2 que pone a funcionar Daytona USA con un timón de PC moderno, pedales y palanca H, sin pelearse con los menús de controles del emulador.

[Read in English](README.md)

## Por qué existe esto

Cuando tenía unos 15 años soñaba con jugar Daytona USA en mi casa, en mi pantalla, con mi propio timón y force feedback de verdad. Muchos años después por fin tengo un Logitech G920 con palanca H, así que fue lo primero que quise hacer con él. El emulador de Model 2 lo corre perfecto, pero hacer funcionar el timón fue un enredo. El menú de controles es incómodo, los pedales quedaban invertidos, apenas existía el archivo de controles dejaban de funcionar las teclas de Test y Service, los botones del timón no hacían nada en los menús, y en algún momento todo se congeló en plena carrera.

Después de mucha prueba y error (y de leer el archivo de configuración binario del emulador byte por byte) terminé con esto: un lanzador con la lista de juegos, una pantalla para probar el timón y un asistente que escribe el archivo de controles por ti.

## Qué hace

- Lista tus juegos de carreras de Model 2 de la carpeta ROMS y los abre con Enter o doble clic
- Pantalla de prueba que muestra en vivo todos los ejes y botones del timón, para ver qué está leyendo Windows de verdad
- Un asistente: giras el timón, pisas cada pedal, presionas los botones que quieres para Start, Coin, las cuatro vistas y los cuatro cambios de la palanca H, y escribe `CFG\daytona.input` para Daytona y todas sus versiones
- Casillas para lo que uno normalmente quiere (pantalla completa, pantalla ancha, FSAA, force feedback, volver a neutro al soltar la palanca)
- Un deslizador para la fuerza del force feedback que ajusta todas las ganancias del emulador de una vez
- Inglés o español según el idioma de tu Windows (o lo fuerzas con `-Lang en` / `-Lang es`)

## Cómo se arma

1. Consigue el Model 2 Emulator 1.1a de ElSemi y pon la carpeta `M2emulator_1.1a` junto a estos archivos. Aquí no lo incluyo, ni ROMs tampoco, necesitas las tuyas.
2. Pon los zip de las ROMs en `M2emulator_1.1a\ROMS`. Las variantes de Daytona como GTX necesitan también el `daytona.zip` padre.
3. Doble clic en `Play.bat`.
4. Presiona "Probar timón y pedales", elige tu timón, presiona "Asistente" y sigue los pasos. Después "Guardar controles en Daytona".
5. Escoge el juego y dale Enter.

La carpeta debe quedar así:

```
Daytona-Wheel-Launcher\
  Play.bat
  Launcher.ps1
  M2emulator_1.1a\
    emulator_multicpu.exe
    EMULATOR.INI
    ROMS\daytona.zip ...
```

La primera vez que abras Daytona, entra al menú de Test (F2, o el botón que escogiste) y pon la red en "Single" si te sale el error NETWORK BOARD NOT PRESENT. De paso corre el input test ahí para revisar que todo se mueva hacia donde es.

## Lo que aprendí a las malas

- Nunca cambies la configuración del software del timón (G HUB, Logitech Profiler, etc.) ni lo desconectes con el emulador abierto. El emulador se queda con una conexión muerta y se congelan todos los controles hasta que lo reinicias. Esta me costó horas.
- Los pedales Logitech descansan arriba del eje, así que acelerador y freno van invertidos. El asistente lo detecta solo.
- Cuando un juego ya tiene su archivo `.input`, se pierden las teclas por defecto, incluidas F1/F2 para Service/Test. El lanzador las vuelve a escribir si no les asignas botones del timón.
- Si asignas controles a mano en el menú del emulador, no dejes entradas tipo "Up 4" / "Down 4" en los cambios. Son direcciones de eje, no la cruceta, y me dejaban la primera pegada.
- El force feedback en el G920 se siente bien entre 25 y 35%. Al 100% el timón se enloquece en el primer choque.

Los detalles del formato `.input` están en [docs/INPUT_FORMAT.md](docs/INPUT_FORMAT.md) y la configuración que uso en [docs/MY_SETTINGS.md](docs/MY_SETTINGS.md) (en inglés), por si quieres hacer tu propia herramienta o soportar otro juego.

## Límites

- El asistente solo escribe la distribución de Daytona (Daytona USA, GTX, '93, Special Edition, Turbo, To The Maxx...). Los demás juegos de carreras salen en la lista y abren bien, pero sus controles van distinto, así que para esos usa "Asignar controles a este juego".
- Solo Windows. Es un script de PowerShell con ventana WinForms, no hay que instalar nada.
- Probado con un Logitech G920 y su palanca H. Otros timones deberían funcionar porque los lee como cualquier control de juegos de Windows, pero cuéntame cómo te va.

## Gracias

A ElSemi por el emulador de Model 2, que sigue siendo la mejor forma de jugar estos juegos más de diez años después. Y a la gente de los foros que fue documentando pedazos de la configuración de controles con los años.

## La parte aburrida

Proyecto de fan, sin fines comerciales, sin relación con Sega. No incluye emulador, ROMs ni archivos de juegos. Licencia MIT, ver [LICENSE](LICENSE).
