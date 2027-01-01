import 'dart:async';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_kit/flutter_kit.dart';
import 'package:synchronized/synchronized.dart';

class HomePage extends StatefulWidget {
  final String title;
  final String? splashImage;

  const HomePage({super.key, required this.title, this.splashImage});

  @override
  // ignore: library_private_types_in_public_api
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // scalars
  bool _isLoading = true;
  String _imagePath = "";
  String _mrpImagePath = "";
  String _invoiceImagePath = "";
  int _cntScanned = 0;
  int _cntUploaded = 0;

  // lists

  // controllers, listeners and focus nodes
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _countController = TextEditingController(
    text: "1",
  );
  final _formKey = GlobalKey<FormState>();
  final _lockUpload = Lock();
  final _lockInit = Lock();

  @override
  initState() {
    super.initState();

    _processPendingUploads();
    refresh();
  }

  @override
  dispose() {
    // clear all lists and maps

    // dispose all controllers and focus nodes
    _barcodeController.dispose();
    _countController.dispose();

    // listeners

    super.dispose();
  }

  Future<void> refresh() async {
    setState(() {
      _isLoading = true;
    });

    setState(() {
      _isLoading = false;
    });
  }

  Widget _createDashboard(BuildContext context) {
    return JWidgets().createTopLevelCard(
      context: context,
      title: "Dashboard",
      child: Align(
        alignment: AlignmentGeometry.centerLeft,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text("Scanned products:")),
                  Expanded(child: Text(_cntScanned.toString())),
                  SizedBox(height: 10, width: 10),
                ],
              ),

              Row(
                children: [
                  Expanded(child: Text("Uploaded products:")),
                  Expanded(child: Text(_cntUploaded.toString())),
                  SizedBox(
                    height: 10,
                    width: 10,
                    child: (_cntScanned != _cntUploaded)
                        ? CircularProgressIndicator()
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _createProductTile(BuildContext context) {
    return JWidgets().createTopLevelCard(
      context: context,
      title: "Scanned product",
      child: Column(
        children: [
          // barcode field
          Row(
            children: [
              const Text("Barcode"),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _barcodeController,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please scan a barcode';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),

          // captured image thumbnails
          if (_imagePath.isNotEmpty ||
              _mrpImagePath.isNotEmpty ||
              _invoiceImagePath.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (_imagePath.isNotEmpty)
                    _createImageThumbnail(
                      context: context,
                      label: "Product",
                      imagePath: _imagePath,
                      onRemove: () {
                        setState(() {
                          Utils().tryExecute(() => File(_imagePath).delete());
                          _imagePath = "";
                        });
                      },
                    ),
                  if (_mrpImagePath.isNotEmpty)
                    _createImageThumbnail(
                      context: context,
                      label: "MRP",
                      imagePath: _mrpImagePath,
                      onRemove: () {
                        setState(() {
                          Utils().tryExecute(
                            () => File(_mrpImagePath).delete(),
                          );
                          _mrpImagePath = "";
                        });
                      },
                    ),
                  if (_invoiceImagePath.isNotEmpty)
                    _createImageThumbnail(
                      context: context,
                      label: "Invoice",
                      imagePath: _invoiceImagePath,
                      onRemove: () {
                        setState(() {
                          Utils().tryExecute(
                            () => File(_invoiceImagePath).delete(),
                          );
                          _invoiceImagePath = "";
                        });
                      },
                    ),
                ],
              ),
            ),
          ],

          // scan and image capture buttons
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    // save previous scan
                    if (_barcodeController.text.isNotEmpty &&
                        _imagePath.isNotEmpty) {
                      await _onSave(context);
                    }

                    // clear the contents
                    setState(() {
                      if (_imagePath.isNotEmpty) {
                        Utils().tryExecute(() => File(_imagePath).delete());
                        _imagePath = "";
                      }
                      if (_mrpImagePath.isNotEmpty) {
                        Utils().tryExecute(() => File(_mrpImagePath).delete());
                        _mrpImagePath = "";
                      }
                      if (_invoiceImagePath.isNotEmpty) {
                        Utils().tryExecute(
                          () => File(_invoiceImagePath).delete(),
                        );
                        _invoiceImagePath = "";
                      }
                      _barcodeController.clear();
                      _countController.text = "1";
                    });

                    // show scanner
                    if (context.mounted) {
                      JWidgets().showBarcodeScanner(context, (String value) {
                        setState(() {
                          _barcodeController.text = value;
                        });
                      });
                    }
                  },
                  icon: Icon(
                    _barcodeController.text.isNotEmpty
                        ? Icons.check_circle
                        : CupertinoIcons.barcode_viewfinder,
                    size: 18,
                  ),
                  label: const Text("Barcode"),
                ),
                _createCaptureButton(
                  context: context,
                  label: "Product",
                  isCaptured: _imagePath.isNotEmpty,
                  lowres: true,
                  onCaptured: (String path) {
                    setState(() {
                      if (_imagePath.isNotEmpty) {
                        Utils().tryExecute(() => File(_imagePath).delete());
                      }
                      _imagePath = path;
                    });
                  },
                ),
                _createCaptureButton(
                  context: context,
                  label: "MRP",
                  isCaptured: _mrpImagePath.isNotEmpty,
                  lowres: true,
                  onCaptured: (String path) {
                    setState(() {
                      if (_mrpImagePath.isNotEmpty) {
                        Utils().tryExecute(() => File(_mrpImagePath).delete());
                      }
                      _mrpImagePath = path;
                    });
                  },
                ),
                _createCaptureButton(
                  context: context,
                  label: "Invoice",
                  isCaptured: _invoiceImagePath.isNotEmpty,
                  lowres: false,
                  onCaptured: (String path) {
                    setState(() {
                      if (_invoiceImagePath.isNotEmpty) {
                        Utils().tryExecute(
                          () => File(_invoiceImagePath).delete(),
                        );
                      }
                      _invoiceImagePath = path;
                    });
                  },
                ),
              ],
            ),
          ),

          // number of products
          const SizedBox(height: 8),
          Row(
            children: [
              const Text("No. of products"),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _countController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: "1"),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null;
                    }
                    final int? parsed = int.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid positive number';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),

          // buttons
          const SizedBox(height: 8),
          Row(
            children: [
              // cancel button
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    _formKey.currentState?.reset();

                    setState(() {
                      if (_imagePath.isNotEmpty) {
                        Utils().tryExecute(() => File(_imagePath).delete());
                        _imagePath = "";
                      }
                      if (_mrpImagePath.isNotEmpty) {
                        Utils().tryExecute(() => File(_mrpImagePath).delete());
                        _mrpImagePath = "";
                      }
                      if (_invoiceImagePath.isNotEmpty) {
                        Utils().tryExecute(
                          () => File(_invoiceImagePath).delete(),
                        );
                        _invoiceImagePath = "";
                      }

                      _barcodeController.clear();
                      _countController.text = "1";
                    });
                  },
                  child: Text("Reset"),
                ),
              ),

              // save button
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _onSave(context),
                  child: Text("Save"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _createImageThumbnail({
    required BuildContext context,
    required String label,
    required String imagePath,
    required VoidCallback onRemove,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(imagePath),
                fit: BoxFit.cover,
                width: 64,
                height: 64,
              ),
            ),
            Positioned(
              top: 2,
              right: 2,
              child: InkWell(
                onTap: onRemove,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: const Icon(Icons.close, size: 12, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _createCaptureButton({
    required BuildContext context,
    required String label,
    required bool isCaptured,
    required bool lowres,
    required ValueChanged<String> onCaptured,
  }) {
    return OutlinedButton.icon(
      onPressed: () async {
        final String path = await JWidgets().showCamera(lowres: lowres) ?? "";

        if (!context.mounted) return;
        if (path.isNotEmpty) {
          onCaptured(path);
        }
      },
      icon: Icon(
        isCaptured ? Icons.check_circle : Icons.camera_alt,
        size: 18,
      ),
      label: Text(label),
    );
  }

  Future<void> _onSave(BuildContext context) async {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    if (_imagePath.isEmpty) {
      Toaster().error("Please take a picture of the product");
      return;
    }

    final String barcode = _barcodeController.text;
    final String productPath = _imagePath;
    final String mrpPath = _mrpImagePath;
    final String invoicePath = _invoiceImagePath;
    final String countText = _countController.text.trim();
    final int count = countText.isEmpty ? 1 : (int.tryParse(countText) ?? 1);

    // create product details text file
    final String dir = File(productPath).parent.path;
    final String detailsPath = "$dir/${barcode}_details.txt";
    await File(detailsPath).writeAsString("barcode: $barcode\ncount: $count\n");

    setState(() {
      _imagePath = "";
      _mrpImagePath = "";
      _invoiceImagePath = "";
      _barcodeController.clear();
      _countController.text = "1";
      _cntScanned++;
    });

    _queueUpload(
      barcode: barcode,
      productPath: productPath,
      mrpPath: mrpPath,
      invoicePath: invoicePath,
      detailsPath: detailsPath,
    );
  }

  Future<void> _processPendingUploads() async {
    await _lockInit.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final Set<String> keys = prefs.getKeys();
      final Map<
        String,
        ({
          String? productPath,
          String? mrpPath,
          String? invoicePath,
          String? detailsPath,
        })
      >
      pending = {};

      for (final key in keys) {
        if (key.startsWith("product_")) {
          final String barcode = key.substring("product_".length);
          final String? path = await LS().read(key);
          if (path != null && path.isNotEmpty) {
            final existing = pending[barcode];
            pending[barcode] = (
              productPath: path,
              mrpPath: existing?.mrpPath,
              invoicePath: existing?.invoicePath,
              detailsPath: existing?.detailsPath,
            );
          }
        } else if (key.startsWith("mrp_")) {
          final String barcode = key.substring("mrp_".length);
          final String? path = await LS().read(key);
          if (path != null && path.isNotEmpty) {
            final existing = pending[barcode];
            pending[barcode] = (
              productPath: existing?.productPath,
              mrpPath: path,
              invoicePath: existing?.invoicePath,
              detailsPath: existing?.detailsPath,
            );
          }
        } else if (key.startsWith("invoice_")) {
          final String barcode = key.substring("invoice_".length);
          final String? path = await LS().read(key);
          if (path != null && path.isNotEmpty) {
            final existing = pending[barcode];
            pending[barcode] = (
              productPath: existing?.productPath,
              mrpPath: existing?.mrpPath,
              invoicePath: path,
              detailsPath: existing?.detailsPath,
            );
          }
        } else if (key.startsWith("details_")) {
          final String barcode = key.substring("details_".length);
          final String? path = await LS().read(key);
          if (path != null && path.isNotEmpty) {
            final existing = pending[barcode];
            pending[barcode] = (
              productPath: existing?.productPath,
              mrpPath: existing?.mrpPath,
              invoicePath: existing?.invoicePath,
              detailsPath: path,
            );
          }
        }
      }

      for (final entry in pending.entries) {
        _queueUpload(
          barcode: entry.key,
          productPath: entry.value.productPath,
          mrpPath: entry.value.mrpPath,
          invoicePath: entry.value.invoicePath,
          detailsPath: entry.value.detailsPath,
        );

        if (mounted) {
          setState(() {
            _cntScanned++;
          });
        }
      }
    });
  }

  Future<void> _queueUpload({
    required String barcode,
    String? productPath,
    String? mrpPath,
    String? invoicePath,
    String? detailsPath,
  }) async {
    final String productKey = "product_$barcode";
    final String mrpKey = "mrp_$barcode";
    final String invoiceKey = "invoice_$barcode";
    final String detailsKey = "details_$barcode";

    if (productPath != null && productPath.isNotEmpty) {
      await LS().write(productKey, productPath);
    }
    if (mrpPath != null && mrpPath.isNotEmpty) {
      await LS().write(mrpKey, mrpPath);
    }
    if (invoicePath != null && invoicePath.isNotEmpty) {
      await LS().write(invoiceKey, invoicePath);
    }
    if (detailsPath != null && detailsPath.isNotEmpty) {
      await LS().write(detailsKey, detailsPath);
    }

    await _lockUpload.synchronized(() async {
      bool productDone = productPath == null || productPath.isEmpty;
      bool mrpDone = mrpPath == null || mrpPath.isEmpty;
      bool invoiceDone = invoicePath == null || invoicePath.isEmpty;
      bool detailsDone = detailsPath == null || detailsPath.isEmpty;

      if (!productDone) {
        final ext = '.${productPath.split('.').last}';
        final bool uploadStatus = await Utils().uploadFileToDrive(
          productPath,
          "$barcode$ext",
        );

        if (uploadStatus) {
          Utils().tryExecute(() => LS().delete(productKey));
          Utils().tryExecute(() => File(productPath).delete());
          productDone = true;
        }
      }

      if (!mrpDone) {
        final ext = '.${mrpPath.split('.').last}';
        final bool uploadStatus = await Utils().uploadFileToDrive(
          mrpPath,
          "${barcode}_mrp$ext",
        );

        if (uploadStatus) {
          Utils().tryExecute(() => LS().delete(mrpKey));
          Utils().tryExecute(() => File(mrpPath).delete());
          mrpDone = true;
        }
      }

      if (!invoiceDone) {
        final ext = '.${invoicePath.split('.').last}';
        final bool uploadStatus = await Utils().uploadFileToDrive(
          invoicePath,
          "${barcode}_invoice$ext",
        );

        if (uploadStatus) {
          Utils().tryExecute(() => LS().delete(invoiceKey));
          Utils().tryExecute(() => File(invoicePath).delete());
          invoiceDone = true;
        }
      }

      if (!detailsDone) {
        final bool uploadStatus = await Utils().uploadFileToDrive(
          detailsPath,
          "${barcode}_details.txt",
        );

        if (uploadStatus) {
          Utils().tryExecute(() => LS().delete(detailsKey));
          Utils().tryExecute(() => File(detailsPath).delete());
          detailsDone = true;
        }
      }

      if (productDone && mrpDone && invoiceDone && detailsDone) {
        _cntUploaded++;
      }

      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ResponsiveScaffold(
          // title
          title: widget.title,

          // toolbar icons
          // toolbarActions: [ResponsiveToolbarAction(icon: Icon(Icons.refresh))],

          // body
          body: RefreshIndicator(
            onRefresh: refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Center(
                  child: Column(
                    children: [
                      // leave some space at top
                      const SizedBox(height: 10),

                      _createDashboard(context),
                      Form(key: _formKey, child: _createProductTile(context)),

                      // leave some space at bottom
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // circular progress indicator
        if (_isLoading) LoadingOverlay(image: widget.splashImage),
      ],
    );
  }
}
