import com.android.apksig.ApkVerifier;
import com.android.apksig.apk.ApkUtils;
import java.io.File;
import java.nio.ByteBuffer;
import java.util.zip.ZipFile;
import java.nio.charset.StandardCharsets;
class PackageCheck {
    static void require(boolean condition, String message) {
        if(!condition) throw new IllegalStateException(message);
    }
    public static void main(String[] args) throws Exception {
        try (ZipFile zip = new ZipFile(args[0])) {
            byte[] data = zip.getInputStream(zip.getEntry("AndroidManifest.xml")).readAllBytes();
            String name = ApkUtils.getPackageNameFromBinaryAndroidManifest(ByteBuffer.wrap(data));
            String utf16 = new String(data, StandardCharsets.UTF_16LE);
            String utf8 = new String(data, StandardCharsets.UTF_8);
            var result = new ApkVerifier.Builder(new File(args[0])).build().verify();
            require(result.isVerified() && result.getSignerCertificates().size()==1, "Invalid signer");
            System.out.println("APK signature verified");
            require(name.equals("com.collective.vision.preview"), "Expected preview identity");
            System.out.println("Package " + name);
            for (String s:new String[]{"Vision Counter Preview","counter.AskCameraActivity","collectivevisionpreview"}){
                require(utf16.contains(s) || utf8.contains(s), "Missing "+s);
                System.out.println("Manifest contains " + s);
            }
        }
    }
}
