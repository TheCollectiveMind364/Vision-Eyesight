// Preserved, not compiled. See README.md in this directory.
// Previous body of InventoryActivity.startBarcodeScan.

/*
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning

private fun startBarcodeScan() {
    val options = GmsBarcodeScannerOptions.Builder()
        .setBarcodeFormats(
            Barcode.FORMAT_EAN_13,
            Barcode.FORMAT_EAN_8,
            Barcode.FORMAT_UPC_A,
            Barcode.FORMAT_UPC_E,
            Barcode.FORMAT_CODE_128,
            Barcode.FORMAT_CODE_39,
            Barcode.FORMAT_QR_CODE,
        )
        .enableAutoZoom()
        .build()

    GmsBarcodeScanning.getClient(this, options).startScan()
        .addOnSuccessListener { barcode ->
            val value = barcode.rawValue?.trim().orEmpty()
            if (value.isEmpty()) {
                toast("The scanner returned an empty barcode.")
                return@addOnSuccessListener
            }
            val existing = state.products.firstOrNull { it.barcode.equals(value, ignoreCase = true) }
            searchInput.setText(value)
            if (existing != null) {
                toast("Found ${existing.name}. Select it to review stock or details.")
            } else {
                toast("No catalog match for barcode $value. Review the search result or add a product manually.")
            }
        }
        .addOnCanceledListener {
            // Cancellation is a normal user choice; no state changes.
        }
        .addOnFailureListener { error ->
            toast("Barcode scanner unavailable: ${error.localizedMessage ?: "check Google Play services and try again."}")
        }
}
*/
