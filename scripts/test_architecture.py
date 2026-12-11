import unittest

from check_architecture import violations


class ArchitectureTests(unittest.TestCase):
    def test_direct_firestore_in_view_is_rejected(self):
        self.assertTrue(violations("views/example.dart", "import 'package:cloud_firestore/cloud_firestore.dart';"))

    def test_firestore_adapter_is_allowed(self):
        self.assertFalse(violations("services/firebase_service.dart", "import 'package:cloud_firestore/cloud_firestore.dart';"))

    def test_conditional_import_is_checked(self):
        self.assertTrue(violations("widgets/example.dart", "import 'stub.dart'\n if (dart.library.html) 'package:cloud_functions/cloud_functions.dart';"))

    def test_reverse_dependency_is_rejected(self):
        self.assertTrue(violations("models/example.dart", "export '../views/example.dart';"))

    def test_package_admin_import_is_rejected(self):
        self.assertTrue(violations("views/example.dart", "import 'package:wander_stamp/views/admin/admin_login.dart';"))

    def test_commented_import_is_ignored(self):
        self.assertFalse(violations("views/example.dart", "// import 'package:cloud_firestore/cloud_firestore.dart';"))

    def test_private_model_in_public_widget_is_rejected(self):
        self.assertTrue(violations("widgets/example.dart", "import '../models/private_postcard.dart';"))

    def test_private_model_in_admin_view_is_allowed(self):
        self.assertFalse(violations("views/admin/example.dart", "import '../../models/private_postcard.dart';"))

    def test_full_service_in_public_view_is_rejected(self):
        self.assertTrue(violations("views/example.dart", "import '../services/firebase_service.dart';"))

    def test_public_service_is_allowed(self):
        self.assertFalse(violations("views/example.dart", "import '../services/public_firebase_service.dart';"))
