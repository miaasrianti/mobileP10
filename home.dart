
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController todoController = TextEditingController();

  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // Mengambil data To-Do berdasarkan user yang sedang login
  CollectionReference get todoCollection {
    final user = FirebaseAuth.instance.currentUser!;

    return firestore
        .collection('users')
        .doc(user.uid)
        .collection('todos');
  }

  // Menambahkan To-Do baru
  Future<void> addTodo() async {
    String title = todoController.text.trim();

    if (title.isEmpty) {
      showMessage('Tugas tidak boleh kosong');
      return;
    }

    try {
      await todoCollection.add({
        'title': title,
        'isDone': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      todoController.clear();

      showMessage('Tugas berhasil ditambahkan');
    } catch (e) {
      showMessage('Gagal menambahkan tugas: $e');
    }
  }

  // Mengubah status To-Do menjadi selesai atau belum selesai
  Future<void> toggleTodo(String id, bool value) async {
    try {
      await todoCollection.doc(id).update({
        'isDone': value,
      });
    } catch (e) {
      showMessage('Gagal mengubah status tugas');
    }
  }

  // Menghapus To-Do
  Future<void> deleteTodo(String id) async {
    try {
      await todoCollection.doc(id).delete();

      showMessage('Tugas berhasil dihapus');
    } catch (e) {
      showMessage('Gagal menghapus tugas');
    }
  }

  // Konfirmasi sebelum menghapus tugas
  void confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Tugas'),
          content: const Text(
            'Apakah kamu yakin ingin menghapus tugas ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                deleteTodo(id);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  // Logout akun Firebase Authentication
  Future<void> logout() async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      showMessage('Berhasil logout');
    } catch (e) {
      showMessage('Logout gagal: $e');
    }
  }

  // Menampilkan pesan
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    todoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        title: const Text(
          'My To-Do List',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Informasi pengguna
            Text(
              'Halo, ${user?.email ?? 'Pengguna'}!',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'Apa yang ingin kamu kerjakan hari ini?',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 25),

            // Input tugas
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: todoController,
                    decoration: InputDecoration(
                      hintText: 'Masukkan tugas baru...',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onSubmitted: (_) => addTodo(),
                  ),
                ),

                const SizedBox(width: 10),

                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    onPressed: addTodo,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Icon(Icons.add),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            const Text(
              'Daftar Tugas',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            // Menampilkan data dari Cloud Firestore
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: todoCollection
                    .orderBy('createdAt', descending: true)
                    .snapshots(),

                builder: (context, snapshot) {

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Terjadi kesalahan: ${snapshot.error}',
                      ),
                    );
                  }

                  if (!snapshot.hasData ||
                      snapshot.data!.docs.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.task_alt,
                            size: 70,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Belum ada tugas',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final todos = snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: todos.length,

                    itemBuilder: (context, index) {
                      final todo = todos[index];

                      final id = todo.id;
                      final data =
                          todo.data() as Map<String, dynamic>;

                      final title = data['title'] ?? '';
                      final isDone = data['isDone'] ?? false;

                      return Card(
                        color: Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),

                        child: ListTile(
                          // Checkbox untuk menandai tugas selesai
                          leading: Checkbox(
                            value: isDone,
                            activeColor: Colors.blue,
                            onChanged: (value) {
                              toggleTodo(id, value ?? false);
                            },
                          ),

                          // Nama tugas
                          title: Text(
                            title.toString(),
                            style: TextStyle(
                              fontSize: 15,
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              color: isDone
                                  ? Colors.grey
                                  : Colors.black,
                            ),
                          ),

                          // Status tugas
                          subtitle: Text(
                            isDone ? 'Selesai' : 'Belum selesai',
                            style: TextStyle(
                              color: isDone
                                  ? Colors.green
                                  : Colors.orange,
                              fontSize: 12,
                            ),
                          ),

                          // Tombol hapus
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.red,
                            ),
                            tooltip: 'Hapus tugas',
                            onPressed: () {
                              confirmDelete(id);
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
