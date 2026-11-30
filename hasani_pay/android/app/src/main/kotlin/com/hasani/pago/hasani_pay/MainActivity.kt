package com.hasani.pago.hasani_pay

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.telephony.SmsManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.hasani.pago/sms_nativo"
    private val SMS_PERMISSION_REQUEST_CODE = 1001

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "solicitarPermisoSms" -> {
                    if (ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.SEND_SMS),
                            SMS_PERMISSION_REQUEST_CODE
                        )
                        result.success(false)
                    } else {
                        result.success(true)
                    }
                }
                "enviarSmsNativo" -> {
                    val numero = call.argument<String>("numero")
                    val mensaje = call.argument<String>("mensaje")

                    if (numero.isNullOrBlank() || mensaje.isNullOrBlank()) {
                        result.error("PARAMETROS_INVALIDOS", "Número o mensaje no pueden estar vacíos", null)
                        return@setMethodCallHandler
                    }

                    if (ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.SEND_SMS),
                            SMS_PERMISSION_REQUEST_CODE
                        )
                        result.error("PERMISO_DENEGADO", "Permiso SEND_SMS requerido", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val smsManager: SmsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            applicationContext.getSystemService(SmsManager::class.java)
                        } else {
                            @Suppress("DEPRECATION")
                            SmsManager.getDefault()
                        }

                        val partes = smsManager.divideMessage(mensaje)
                        if (partes.size > 1) {
                            smsManager.sendMultipartTextMessage(numero, null, partes, null, null)
                        } else {
                            smsManager.sendTextMessage(numero, null, mensaje, null, null)
                        }

                        result.success(mapOf(
                            "exitoso" to true,
                            "mensaje" to "SMS transmitido exitosamente a $numero"
                        ))
                    } catch (e: Exception) {
                        result.error("ERROR_ENVIO_SMS", e.localizedMessage ?: "Error al enviar SMS vía chip celular", null)
                    }
                }
                "abrirAppMensajes" -> {
                    val numero = call.argument<String>("numero") ?: ""
                    val mensaje = call.argument<String>("mensaje") ?: ""
                    try {
                        val uri = Uri.parse("smsto:$numero")
                        val intent = Intent(Intent.ACTION_SENDTO, uri).apply {
                            putExtra("sms_body", mensaje)
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR_ABRIR_APP", e.localizedMessage, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
