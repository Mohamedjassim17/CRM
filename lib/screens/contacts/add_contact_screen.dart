import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../Provider/auth_provider.dart';
import '../../Provider/contacts_provider.dart';
import '../../models/contact_model.dart';

class AddContactScreen extends StatefulWidget {
  final Contact? contact; // null means new contact

  const AddContactScreen({super.key, this.contact});

  @override
  State<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final _formKey = GlobalKey<FormState>();
  String name = '';
  String email = '';
  String phone = '';
  Map<String, dynamic> customFields = {};

  List<MapEntry<String, TextEditingController>> customControllers = [];

  @override
  void initState() {
    super.initState();
    if (widget.contact != null) {
      final c = widget.contact!;
      name = c.name;
      email = c.email;
      phone = c.phone;
      customFields = Map<String, dynamic>.from(c.customFields);

      for (var entry in customFields.entries) {
        customControllers.add(
          MapEntry(entry.key, TextEditingController(text: entry.value.toString())),
        );
      }
    }
  }

  void addCustomField() {
    setState(() {
      customControllers.add(MapEntry('', TextEditingController()));
    });
  }

  void removeCustomField(int index) {
    setState(() {
      customControllers[index].value.dispose();
      customControllers.removeAt(index);
    });
  }

  @override
  void dispose() {
    for (var ctrl in customControllers) {
      ctrl.value.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final contactsProvider = Provider.of<ContactsProvider>(context, listen: false);
    final uid = authProvider.user!.uid;

    return Scaffold(
      backgroundColor: Colors.grey.shade200,
      appBar: AppBar(
        title: Text(widget.contact == null ? 'Add Contact' : 'Edit Contact',style:TextStyle(color: Colors.white),),
        backgroundColor: Colors.blue,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Name
              TextFormField(
                initialValue: name,
                decoration: InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  prefixIcon: const Icon(Icons.person),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (v) => v != null && v.isNotEmpty ? null : 'Enter name',
                onChanged: (v) => name = v,
              ),
              const SizedBox(height: 16),

              // Email
              TextFormField(
                initialValue: email,
                decoration: InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  prefixIcon: const Icon(Icons.email),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (v) => v != null && v.contains('@') ? null : 'Enter valid email',
                onChanged: (v) => email = v,
              ),
              const SizedBox(height: 16),

              // Phone
              TextFormField(
                initialValue: phone,
                decoration: InputDecoration(
                  labelText: 'Phone',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  prefixIcon: const Icon(Icons.phone),
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: TextInputType.phone,
                onChanged: (v) => phone = v,
              ),
              const SizedBox(height: 24),

              // Custom Fields Header
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Custom Fields',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade700,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Custom Fields Inputs
              ...customControllers.asMap().entries.map((entry) {
                final idx = entry.key;
                final field = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: TextFormField(
                          initialValue: field.key,
                          decoration: InputDecoration(
                            labelText: 'Field Name',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          onChanged: (val) {
                            final oldKey = field.key;
                            final newKey = val;
                            if (oldKey != newKey) {
                              setState(() {
                                customControllers[idx] = MapEntry(newKey, field.value);
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 5,
                        child: TextFormField(
                          controller: field.value,
                          decoration: InputDecoration(
                            labelText: 'Value',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle, color: Colors.redAccent),
                        tooltip: 'Remove Field',
                        onPressed: () => removeCustomField(idx),
                      )
                    ],
                  ),
                );
              }),

              ElevatedButton.icon(
                onPressed: addCustomField,
                icon: const Icon(Icons.add),
                label: const Text('Add Custom Field',style:TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),

              const SizedBox(height: 30),

              ElevatedButton(
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    final Map<String, dynamic> customMap = {};
                    for (var field in customControllers) {
                      if (field.key.isNotEmpty && field.value.text.isNotEmpty) {
                        customMap[field.key] = field.value.text;
                      }
                    }

                    final contact = Contact(
                      id: widget.contact?.id ?? const Uuid().v4(),
                      name: name,
                      email: email,
                      phone: phone,
                      customFields: customMap,
                    );

                    await contactsProvider.addOrUpdateContact(uid, contact);
                    if (mounted) Navigator.pop(context);
                  }
                },
                child: Text(widget.contact == null ? 'Add Contact' : 'Save Changes'),
                style: ElevatedButton.styleFrom(

                  backgroundColor: Colors.white,

                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600,  inherit: true),
                ),
              ),
            ],
          ),
        ),
      ),

    );
  }
}
