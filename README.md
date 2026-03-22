# Kahoot Practica - Flutter + Firebase

Proyecto con dos apps Flutter:
- **kahoot_profesor_mnf** - App del profesor (crea partidas, controla el juego)
- **kahoot_alumno_mnf** - App del alumno (se une y responde preguntas)

## Requisitos previos
- Flutter SDK instalado (https://flutter.dev)
- Cuenta de Firebase con un proyecto creado

## Configuracion (IMPORTANTE para ejecutar)

Cada app necesita su archivo google-services.json de Firebase.

### Pasos:
1. Ve a https://console.firebase.google.com y crea un proyecto (o usa uno existente)
2. Añade una app Android al proyecto
3. Descarga el archivo google-services.json
4. Coloca el archivo en:
   - kahoot_profesor_mnf/android/app/google-services.json
   - kahoot_alumno_mnf/android/app/google-services.json

## Ejecutar las apps

### App Profesor
```
cd kahoot_profesor_mnf
flutter pub get
flutter run
```

### App Alumno
```
cd kahoot_alumno_mnf
flutter pub get
flutter run
```

## Nota
El archivo google-services.json contiene claves privadas de Firebase y NO se sube al repositorio por seguridad.
