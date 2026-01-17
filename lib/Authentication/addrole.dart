import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AddRole extends StatefulWidget {
  const AddRole({Key? key}) : super(key: key);

  @override
  _AddRoleState createState() => _AddRoleState();
}

class _AddRoleState extends State<AddRole> {
  TextEditingController roleIdcontroller = TextEditingController();
  TextEditingController rolenamecontroller = TextEditingController();
  final CollectionReference roleCollection =
      FirebaseFirestore.instance.collection("Roles");

  void addRole() async {
    String roleId = roleIdcontroller.text.trim();
    String roleName = rolenamecontroller.text.trim();

    if (roleId.isEmpty || roleName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter role name')),
      );
      return;
    }

    try {
      await roleCollection.doc(roleId).set({
        'RoleId': roleId,
        'RoleName': roleName,
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Successfully Added")));
      roleIdcontroller.clear();
      rolenamecontroller.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add role: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Add Role')),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  controller: roleIdcontroller,
                  decoration: InputDecoration(
                    labelText: 'Role Id',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 10),
                TextField(
                  controller: rolenamecontroller,
                  decoration: InputDecoration(
                    labelText: 'Enter Role Name (User/Admin)',
                    border: OutlineInputBorder(),
                  ),
                ),
                SizedBox(height: 10),
                ElevatedButton(
                  onPressed: addRole,
                  child: Text('Submit'),
                ),
              
              ],
            ),
          ),
        ],
      ),
    );
  }
}
