import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Заметки',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: BlocProvider(
        create: (_) => NotesCubit(),
        child: const NotesScreen(),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

// --- МОДЕЛЬ ДАННЫХ ---
class Note {
  static int _nextId = 0;

  final int id;
  final String text;
  final DateTime dateTime;
  final bool isImportant;

  Note({
    int? id,
    required this.text,
    required this.dateTime,
    this.isImportant = false,
  }) : id = id ?? _nextId++;

  Note copyWith({
    String? text,
    DateTime? dateTime,
    bool? isImportant,
  }) {
    return Note(
      id: id,
      text: text ?? this.text,
      dateTime: dateTime ?? this.dateTime,
      isImportant: isImportant ?? this.isImportant,
    );
  }
}

// --- СОСТОЯНИЕ ---
class NotesState {
  final List<Note> notes;
  final int? editingIndex;

  const NotesState({
    required this.notes,
    this.editingIndex,
  });

  NotesState copyWith({
    List<Note>? notes,
    int? editingIndex,
    bool clearEditingIndex = false,
  }) {
    return NotesState(
      notes: notes ?? this.notes,
      editingIndex: clearEditingIndex
          ? null
          : (editingIndex ?? this.editingIndex),
    );
  }
}

// --- ЛОГИКА (CUBIT) ---
class NotesCubit extends Cubit<NotesState> {
  NotesCubit() : super(const NotesState(notes: []));

  void addNote(String text) {
    final newNote = Note(
      text: text,
      dateTime: DateTime.now(),
    );

    emit(
      state.copyWith(
        notes: [...state.notes, newNote],
        clearEditingIndex: true,
      ),
    );
  }

  void updateNote(String text) {
    final index = state.editingIndex;
    if (index == null) return;

    final oldNote = state.notes[index];
    final updatedNote = oldNote.copyWith(
      text: text,
      dateTime: DateTime.now(),
    );

    final updatedNotes = [...state.notes];
    updatedNotes[index] = updatedNote;

    emit(
      state.copyWith(
        notes: updatedNotes,
        clearEditingIndex: true,
      ),
    );
  }

  void startEditing(int index) {
    emit(state.copyWith(editingIndex: index));
  }

  void cancelEditing() {
    emit(state.copyWith(clearEditingIndex: true));
  }

  // Переключение статуса "Важная"
  void toggleImportant(int index) {
    if (index < 0 || index >= state.notes.length) return;

    final oldNote = state.notes[index];
    final updatedNotes = [...state.notes];

    updatedNotes[index] = oldNote.copyWith(
      isImportant: !oldNote.isImportant,
    );

    emit(state.copyWith(notes: updatedNotes));
  }

  // Сброс статуса "Важная" (для свайпа вправо)
  void resetImportant(int index) {
    if (index < 0 || index >= state.notes.length) return;

    final oldNote = state.notes[index];
    if (!oldNote.isImportant) return;

    final updatedNotes = [...state.notes];
    updatedNotes[index] = oldNote.copyWith(isImportant: false);

    emit(state.copyWith(notes: updatedNotes));
  }

  void deleteNote(int index) {
    final updatedNotes = [...state.notes]..removeAt(index);
    int? newEditingIndex = state.editingIndex;

    if (newEditingIndex == index) {
      newEditingIndex = null;
    } else if (newEditingIndex != null && newEditingIndex > index) {
      newEditingIndex = newEditingIndex - 1;
    }

    emit(
      NotesState(
        notes: updatedNotes,
        editingIndex: newEditingIndex,
      ),
    );
  }
}

// --- ИНТЕРФЕЙС ---
class NotesScreen extends StatefulWidget {
  const NotesScreen({Key? key}) : super(key: key);

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dateTime) {
    return '${dateTime.day}.'
        '${dateTime.month}.'
        '${dateTime.year} '
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _saveNote() {
    final cubit = context.read<NotesCubit>();
    final text = _textController.text.trim();

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Напишите что-нибудь!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final wasEditing = cubit.state.editingIndex != null;

    if (wasEditing) {
      cubit.updateNote(text);
    } else {
      cubit.addNote(text);
    }

    _textController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasEditing ? 'Заметка обновлена!' : 'Заметка добавлена!',
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _editNote(int index) {
    final cubit = context.read<NotesCubit>();
    cubit.startEditing(index);

    _textController.text = cubit.state.notes[index].text;
    _textController.selection = TextSelection.collapsed(
      offset: _textController.text.length,
    );
  }

  void _deleteNote(int index) {
    final cubit = context.read<NotesCubit>();
    final wasEditing = cubit.state.editingIndex == index;

    cubit.deleteNote(index);

    if (wasEditing) {
      _textController.clear();
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Заметка удалена'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _toggleImportant(int index) {
    final cubit = context.read<NotesCubit>();
    final wasImportant = cubit.state.notes[index].isImportant;

    cubit.toggleImportant(index);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasImportant
              ? 'Статус важности снят'
              : 'Заметка отмечена как важная ⭐️',
        ),
        backgroundColor: wasImportant ? Colors.orange : Colors.amber,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _resetImportant(int index) {
    final cubit = context.read<NotesCubit>();
    final note = cubit.state.notes[index];

    if (!note.isImportant) return;

    cubit.resetImportant(index);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Статус важности снят'),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 1),
      ),
    );
  }

  // Просмотр полного текста
  void _showFullNote(Note note) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Просмотр заметки'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (note.isImportant) ...[
                  const Text(
                    '⭐️ Важная заметка',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  note.text,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                Text(
                  _formatDate(note.dateTime),
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Закрыть'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Заметки'),
        backgroundColor: Colors.blue,
      ),
      body: BlocBuilder<NotesCubit, NotesState>(
        builder: (context, state) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        decoration: InputDecoration(
                          hintText: 'Введите заметку...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _saveNote,
                      child: Text(
                        state.editingIndex == null ? 'Добавить' : 'Сохранить',
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.notes.isEmpty
                    ? const Center(
                        child: Text(
                          'Пока нет заметок',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        itemCount: state.notes.length,
                        itemBuilder: (context, index) {
                          final note = state.notes[index];

                          return Dismissible(
                            key: ValueKey(note.id),
                            direction: DismissDirection.horizontal,
                            // Фон при свайпе вправо (снятие статуса)
                            background: Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              color: note.isImportant ? Colors.orange : Colors.blueGrey,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    note.isImportant ? Icons.star : Icons.star_border,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    note.isImportant ? 'Снять важность' : 'Обычная заметка',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                            // Фон при свайпе влево (удаление)
                            secondaryBackground: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              color: Colors.red,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Удалить', style: TextStyle(color: Colors.white)),
                                  SizedBox(width: 8),
                                  Icon(Icons.delete, color: Colors.white),
                                ],
                              ),
                            ),
                            confirmDismiss: (direction) async {
                              // Свайп влево (удаление)
                              if (direction == DismissDirection.endToStart) {
                                return true;
                              }
                              // Свайп вправо (снять статус)
                              if (direction == DismissDirection.startToEnd) {
                                _resetImportant(index);
                                return false; // Карточка остается на месте
                              }
                              return false;
                            },
                            onDismissed: (direction) {
                              if (direction == DismissDirection.endToStart) {
                                _deleteNote(index);
                              }
                            },
                            child: Card(
                              color: note.isImportant ? Colors.amber.shade100 : null,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: GestureDetector(
                                onDoubleTap: () => _toggleImportant(index),
                                child: ListTile(
                                  onTap: () => _showFullNote(note),
                                  onLongPress: () => _editNote(index),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(note.text),
                                      ),
                                      if (note.isImportant)
                                        const Padding(
                                          padding: EdgeInsets.only(left: 8),
                                          child: Text('⭐️'),
                                        ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    _formatDate(note.dateTime),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit,
                                          color: Colors.blue,
                                        ),
                                        onPressed: () => _editNote(index),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => _deleteNote(index),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}