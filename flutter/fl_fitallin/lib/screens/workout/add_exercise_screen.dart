import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/exercise.dart';
import '../../models/muscle_groups.dart';


typedef SaveExercise = Future<void>
Function(Exercise exercise);

class AddExerciseScreen extends StatefulWidget{
  const AddExerciseScreen({
    super.key,
    required this.title,
    this.initial,
    required this.onSave});

  final Future<void> Function(Exercise exercise) onSave;
  final String title;
  final Exercise? initial;



  @override
  State<AddExerciseScreen> createState() => _AddExerciseScreenState();
}

class _AddExerciseScreenState extends State<AddExerciseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _recoveryController = TextEditingController();
  String? _muscleGroup;

  final _imagePicker = ImagePicker();
  XFile? _image;
  XFile? _gif;


  @override
  void initState(){
    super.initState();

    // dati presenti in modalità modifica esercizio utente
    if (widget.initial != null) {
      _nameController.text = widget.initial!.name;
      _muscleGroup = widget.initial!.muscleGroup;
      _descriptionController.text = widget.initial!.description;
      _recoveryController.text = widget.initial!.recovery?.toString() ?? '';

      if(widget.initial!.imageUri != null) {
        _image = XFile(widget.initial!.imageUri ?? '');
      }

      if(widget.initial!.gifUri != null) {
        _gif = XFile(widget.initial!.gifUri ?? '');
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _recoveryController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _image = picked;
      });
    }
  }

  Future<void> _pickGif() async {
    final picked = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _gif = picked;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final exercise = Exercise(
      name: _nameController.text.trim(),
      muscleGroup: _muscleGroup ?? 'Personalizzato',
      description: _descriptionController.text,
      imageUri: _image?.path,
      gifUri: _gif?.path,
      recovery: int.tryParse(_recoveryController.text),
      isCustom: true,
    );
    await widget.onSave(exercise);
    if (!mounted) return;
    Navigator.pop(context, true);

  }

  @override
  Widget build(BuildContext context) {
    Widget imagePreview() =>
        InkWell(
          onTap: _pickImage,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 120,
            width: 120,
            decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            child: _image == null ? Text(
                'Inserisci\nimmagine', textAlign: TextAlign.center, style: Theme
                .of(context)
                .textTheme
                .bodyMedium) : Image.file(
                File(_image!.path), fit: BoxFit.cover),
          ),
        );

    Widget gifPreview() =>
        InkWell(
          onTap: _pickGif,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 120,
            width: 120,
            decoration: BoxDecoration(
                color: Colors.grey,
                borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            child: _gif == null ? Text('Inserisci qui la GIF', style: Theme
                .of(context)
                .textTheme
                .bodyMedium) : Image.file(File(_gif!.path), fit: BoxFit.cover),
          ),
        );
    return Scaffold(
        backgroundColor: Theme
            .of(context)
            .scaffoldBackgroundColor,
        appBar: AppBar(
            title: Text(widget.title)),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    imagePreview(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nome Esercizio',
                          hintText: 'Lat Machine',
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                        (v == null || v
                            .trim()
                            .isEmpty) ? 'Nome obbligatorio' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                gifPreview(),
                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Seleziona...',
                    border: OutlineInputBorder(),
                  ),
                  value: _muscleGroup,
                  dropdownColor: const Color(0xFF2A2925),
                  selectedItemBuilder: (context) => MuscleGroups.all.map((g) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        g,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600),
                      ),
                    );
                  }).toList(),
                  items: MuscleGroups.all
                      .map((g) =>
                      DropdownMenuItem(
                        value: g,
                        child: Text(g,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: Color(0xFFF5F1D0)
                            )),
                      ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _muscleGroup = v),
                  validator: (v) =>
                  (v == null || v.isEmpty)
                      ? 'Seleziona un gruppo muscolare'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _recoveryController,
                  decoration: const InputDecoration(
                    labelText: 'Tempo di riposo',
                    hintText: '30 secondi',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v
                        .trim()
                        .isEmpty) {
                      return 'Tempo di riposo obbligatorio';
                    }
                    final n = int.tryParse(v);
                    if (n == null || n < 0) {
                      return 'Tempo di riposo non valido';
                    }
                    return null;
                  },
                  textInputAction: TextInputAction.next,
                ),

                const SizedBox(height: 12),
                TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Descrizione',
                      hintText: 'Scrivi una descrizione...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 15,
                    validator: (v) =>
                    (v == null || v
                        .trim()
                        .isEmpty) ? 'La descrizione è obbligatoria' : null,
                    textInputAction: TextInputAction.done
                ),

                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Annulla'),
                      ),

                      ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme
                              .of(context)
                              .primaryColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text('Salva',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        )
    );
  }


}
