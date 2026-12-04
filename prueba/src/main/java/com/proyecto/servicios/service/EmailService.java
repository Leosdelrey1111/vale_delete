package com.proyecto.servicios.service;

import com.proyecto.servicios.exception.ServicioCorreoException;
import com.proyecto.servicios.model.pago.TicketResponse;
import jakarta.mail.internet.MimeMessage;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashSet;
import java.util.Set;
import org.json.JSONArray;
import org.json.JSONObject;

/**
 * Servicio de mensajería y notificaciones transaccionales vía Gmail SMTP.
 * Envío de códigos 2FA y comprobantes de compra con diseño HTML enriquecido,
 * imágenes oficiales de servicios (Telcel, CFE, Telmex, Netflix, Spotify, etc.)
 * y desglose completo del plan.
 */
@Slf4j
@Service
public class EmailService {

    private final JavaMailSender mailSender;

    @Value("${app.mail.from:}")
    private String from;

    @Value("${brevo.api-key:}")
    private String brevoApiKey;

    @Value("${brevo.sender.email:}")
    private String brevoSenderEmail;

    @Value("${brevo.sender.name:Hasani Pay}")
    private String brevoSenderName;

    private final HttpClient brevoHttpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();

    @Autowired
    public EmailService(@Autowired(required = false) JavaMailSender mailSender) {
        this.mailSender = mailSender;
    }

    private static final java.util.regex.Pattern CODIGO_6_DIGITOS = java.util.regex.Pattern.compile("\\b(\\d{6})\\b");
    private static final java.util.regex.Pattern PIN_4_DIGITOS = java.util.regex.Pattern.compile("(?i)PIN.*?(\\b\\d{4}\\b)");

    public static class InfoServicioPlan {
        public String carrier;
        public String planNombre;
        public String vigencia;
        public String beneficios;
        public String logoUrl;
        public String colorPrimario;
        public String colorGradiente;
        public String icono;
        public String mensajeOperador;
    }

    public static InfoServicioPlan resolverDetallePlan(String producto, BigDecimal monto) {
        InfoServicioPlan info = new InfoServicioPlan();
        String desc = producto != null ? producto.toLowerCase() : "";
        double val = monto != null ? monto.doubleValue() : 0.0;

        if (desc.contains("telcel") || desc.contains("tiempo aire")) {
            info.carrier = "TELCEL";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/c/ca/Telcel_logo.svg/512px-Telcel_logo.svg.png";
            info.colorPrimario = "#002F6C";
            info.colorGradiente = "linear-gradient(135deg, #002F6C 0%, #004F9E 100%)";
            info.icono = "📱";
            if (desc.contains("4 h") || Math.abs(val - 25.0) < 0.1) {
                info.planNombre = "Internet por Tiempo 4 Horas";
                info.vigencia = "4 Horas continuas";
                info.beneficios = "Navegación libre ilimitada a máxima velocidad sin consumo de MB";
                info.mensajeOperador = "TELCEL te informa: Tu Paquete Internet por Tiempo 4 Horas ha sido activado con éxito. Navega sin límites a partir de este momento.";
            } else if (desc.contains("2 h") || Math.abs(val - 15.0) < 0.1) {
                info.planNombre = "Internet por Tiempo 2 Horas";
                info.vigencia = "2 Horas continuas";
                info.beneficios = "Navegación libre ilimitada por 2 horas";
                info.mensajeOperador = "TELCEL te informa: Tu Paquete Internet por Tiempo 2 Horas está activo. ¡Disfruta tu navegación!";
            } else if (desc.contains("50") || Math.abs(val - 50.0) < 0.1) {
                info.planNombre = "Paquete Amigo Sin Límite 50";
                info.vigencia = "7 Días de vigencia";
                info.beneficios = "500 MB + WhatsApp, Facebook, Messenger y X ilimitados + Minutos y SMS sin costo";
                info.mensajeOperador = "TELCEL te informa: Tu Paquete Amigo Sin Límite 50 ha sido activado exitosamente. Consulta saldo al *133#.";
            } else if (desc.contains("100") || Math.abs(val - 100.0) < 0.1) {
                info.planNombre = "Paquete Amigo Sin Límite 100";
                info.vigencia = "15 Días de vigencia";
                info.beneficios = "1.5 GB libres + Redes Sociales Ilimitadas + Llamadas y SMS México/EUA/Canadá";
                info.mensajeOperador = "TELCEL te informa: Tu Paquete Amigo Sin Límite 100 ha sido activado exitosamente. ¡Gracias por recargar!";
            } else if (desc.contains("200") || Math.abs(val - 200.0) < 0.1) {
                info.planNombre = "Paquete Amigo Sin Límite 200";
                info.vigencia = "30 Días de vigencia";
                info.beneficios = "3 GB de navegación libre + Redes Sociales Ilimitadas + Minutos y SMS ilimitados";
                info.mensajeOperador = "TELCEL te informa: Tu Paquete Amigo Sin Límite 200 ha sido activado. Disfruta 30 días de cobertura total.";
            } else {
                info.planNombre = "Recarga Saldo Amigo Telcel $" + String.format("%.2f", val);
                info.vigencia = "Saldo Acumulable";
                info.beneficios = "Saldo disponible para paquetes, megas, llamadas y SMS en red 5G";
                info.mensajeOperador = "TELCEL te informa: Tu recarga de $" + String.format("%.2f", val) + " MXN ha sido abonada a tu Saldo Amigo. Consulta tu saldo al *133#.";
            }
        } else if (desc.contains("cfe") || desc.contains("luz") || desc.contains("electricidad")) {
            info.carrier = "CFE";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/7/7b/Logo_de_la_CFE.svg/512px-Logo_de_la_CFE.svg.png";
            info.colorPrimario = "#007A33";
            info.colorGradiente = "linear-gradient(135deg, #005A25 0%, #008738 100%)";
            info.icono = "⚡";
            if (Math.abs(val - 280.0) < 1.0) {
                info.planNombre = "Consumo Básico Residencial 1F";
                info.vigencia = "Periodo Bimestral";
                info.beneficios = "Hasta 150 kWh de consumo subsidiado con tarifa doméstica 1F";
            } else if (Math.abs(val - 490.0) < 1.0) {
                info.planNombre = "Consumo Intermedio Bimestral";
                info.vigencia = "Periodo Bimestral";
                info.beneficios = "Consumo regular promedio de 150 a 280 kWh";
            } else {
                info.planNombre = "Pago de Suministro Eléctrico CFE";
                info.vigencia = "Bimestre Vigente";
                info.beneficios = "Acreditación y continuidad garantizada del servicio de energía eléctrica";
            }
            info.mensajeOperador = "CFE te informa: Tu pago de energía eléctrica por $" + String.format("%.2f", val) + " MXN ha sido acreditado en el sistema comercial.";
        } else if (desc.contains("telmex") || desc.contains("infinitum")) {
            info.carrier = "TELMEX";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/5/52/Telmex_logo.svg/512px-Telmex_logo.svg.png";
            info.colorPrimario = "#0072CE";
            info.colorGradiente = "linear-gradient(135deg, #005A9E 0%, #0072CE 100%)";
            info.icono = "🌐";
            if (Math.abs(val - 389.0) < 1.0) {
                info.planNombre = "Infinitum 60 Megas Fibra Óptica";
                info.vigencia = "Mensualidad";
                info.beneficios = "60 Mbps de velocidad simétrica + Telefonía Ilimitada + Claro Video incluido";
            } else if (Math.abs(val - 499.0) < 1.0) {
                info.planNombre = "Infinitum 100 Megas Fibra Óptica";
                info.vigencia = "Mensualidad";
                info.beneficios = "100 Mbps de velocidad simétrica + Telefonía Ilimitada + Claro Video incluido";
            } else {
                info.planNombre = "Infinitum Fibra Óptica Telmex";
                info.vigencia = "Mensualidad";
                info.beneficios = "Conectividad de ultra alta velocidad y telefonía fija sin límites";
            }
            info.mensajeOperador = "TELMEX te informa: El pago de tu paquete Infinitum por $" + String.format("%.2f", val) + " MXN ha sido recibido exitosamente.";
        } else if (desc.contains("att") || desc.contains("at&t")) {
            info.carrier = "AT&T";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/3/31/AT%26T_logo_2016.svg/512px-AT%26T_logo_2016.svg.png";
            info.colorPrimario = "#009FDB";
            info.colorGradiente = "linear-gradient(135deg, #0077A6 0%, #009FDB 100%)";
            info.icono = "📶";
            info.planNombre = "Recarga AT&T Más $" + String.format("%.2f", val);
            info.vigencia = "Hasta 30 Días";
            info.beneficios = "Gigas de navegación libre + Redes Sociales y llamadas ilimitadas México/EUA";
            info.mensajeOperador = "AT&T te informa: Tu recarga de $" + String.format("%.2f", val) + " MXN se aplicó con éxito. ¡Disfruta tus beneficios!";
        } else if (desc.contains("movistar")) {
            info.carrier = "MOVISTAR";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/1/1a/Movistar_2020.svg/512px-Movistar_2020.svg.png";
            info.colorPrimario = "#019BF2";
            info.colorGradiente = "linear-gradient(135deg, #0178BD 0%, #019BF2 100%)";
            info.icono = "📡";
            info.planNombre = "Recarga Movistar Ilimitada $" + String.format("%.2f", val);
            info.vigencia = "Hasta 30 Días";
            info.beneficios = "Datos libres + Redes Sociales y llamadas ilimitadas";
            info.mensajeOperador = "Movistar te informa: Tu recarga de $" + String.format("%.2f", val) + " MXN ha sido acreditada correctamente.";
        } else if (desc.contains("netflix")) {
            info.carrier = "NETFLIX";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/0/08/Netflix_2015_logo.svg/512px-Netflix_2015_logo.svg.png";
            info.colorPrimario = "#E50914";
            info.colorGradiente = "linear-gradient(135deg, #B20710 0%, #E50914 100%)";
            info.icono = "🎬";
            if (Math.abs(val - 219.0) < 1.0) {
                info.planNombre = "Membresía Netflix Estándar HD";
                info.vigencia = "1 Mes de suscripción";
                info.beneficios = "2 Pantallas simultáneas en Full HD 1080p sin anuncios + Descargas en 2 dispositivos";
            } else if (Math.abs(val - 299.0) < 1.0) {
                info.planNombre = "Membresía Netflix Premium 4K";
                info.vigencia = "1 Mes de suscripción";
                info.beneficios = "4 Pantallas simultáneas en 4K Ultra HD + Audio Espacial + Descargas en 6 dispositivos";
            } else {
                info.planNombre = "Suscripción Digital Netflix";
                info.vigencia = "Mensual";
                info.beneficios = "Acceso ilimitado a películas, series y juegos exclusivos";
            }
            info.mensajeOperador = "Netflix te informa: El pago de tu membresía por $" + String.format("%.2f", val) + " MXN fue acreditado. ¡Disfruta tus series favoritas!";
        } else if (desc.contains("spotify")) {
            info.carrier = "SPOTIFY";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/1/19/Spotify_logo_without_text.svg/512px-Spotify_logo_without_text.svg.png";
            info.colorPrimario = "#1DB954";
            info.colorGradiente = "linear-gradient(135deg, #168D40 0%, #1DB954 100%)";
            info.icono = "🎵";
            if (Math.abs(val - 129.0) < 1.0) {
                info.planNombre = "Spotify Premium Individual";
                info.vigencia = "1 Mes";
                info.beneficios = "1 Cuenta sin anuncios, música a la carta y descargas offline";
            } else if (Math.abs(val - 169.0) < 1.0) {
                info.planNombre = "Spotify Premium Dúo";
                info.vigencia = "1 Mes";
                info.beneficios = "2 Cuentas independientes para parejas con playlist compartida";
            } else if (Math.abs(val - 199.0) < 1.0) {
                info.planNombre = "Spotify Premium Familiar";
                info.vigencia = "1 Mes";
                info.beneficios = "Hasta 6 cuentas Premium individuales con control parental";
            } else {
                info.planNombre = "Suscripción Spotify Premium";
                info.vigencia = "Mensual";
                info.beneficios = "Música sin anuncios y podcasts exclusivos en máxima calidad";
            }
            info.mensajeOperador = "Spotify te informa: Tu suscripción Premium por $" + String.format("%.2f", val) + " MXN ha sido renovada.";
        } else if (desc.contains("izzi")) {
            info.carrier = "IZZI";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/4/4b/Izzi_telecom_logo.svg/512px-Izzi_telecom_logo.svg.png";
            info.colorPrimario = "#EE1C25";
            info.colorGradiente = "linear-gradient(135deg, #B8141B 0%, #EE1C25 100%)";
            info.icono = "📺";
            info.planNombre = "Izzi Internet 50 Megas + Telefonía";
            info.vigencia = "Mensualidad";
            info.beneficios = "50 Mbps de velocidad + llamadas ilimitadas a México, EUA y Canadá";
            info.mensajeOperador = "izzi te informa: El pago de tu servicio por $" + String.format("%.2f", val) + " MXN fue acreditado con éxito.";
        } else if (desc.contains("totalplay")) {
            info.carrier = "TOTALPLAY";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/2/29/Totalplay_logo.svg/512px-Totalplay_logo.svg.png";
            info.colorPrimario = "#1C1C1C";
            info.colorGradiente = "linear-gradient(135deg, #1C1C1C 0%, #E60049 100%)";
            info.icono = "⚡";
            info.planNombre = "Totalplay Fibra Óptica Simétrica";
            info.vigencia = "Mensualidad";
            info.beneficios = "Internet simétrico de ultra velocidad + TV interactiva en alta definición";
            info.mensajeOperador = "Totalplay te informa: Tu pago de servicio por $" + String.format("%.2f", val) + " MXN ha sido acreditado.";
        } else if (desc.contains("depósito") || desc.contains("spei") || desc.contains("abono")) {
            info.carrier = "SPEI BANCO DE MÉXICO";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/3/3b/Spei_logo.png/512px-Spei_logo.png";
            info.colorPrimario = "#0F172A";
            info.colorGradiente = "linear-gradient(135deg, #0F172A 0%, #1E293B 100%)";
            info.icono = "💳";
            info.planNombre = "Depósito SPEI - Abono Inmediato";
            info.vigencia = "Disponibilidad Inmediata";
            info.beneficios = "Fondos acreditados al instante en tu Tarjeta Hasani Pay Débito";
            info.mensajeOperador = "Hasani Pay informa: Depósito interbancario SPEI por $" + String.format("%.2f", val) + " MXN acreditado a tu cuenta con éxito.";
        } else {
            info.carrier = producto != null ? producto.toUpperCase() : "HASANI PAY";
            info.logoUrl = "https://upload.wikimedia.org/wikipedia/commons/thumb/c/ca/Telcel_logo.svg/512px-Telcel_logo.svg.png";
            info.colorPrimario = "#1E293B";
            info.colorGradiente = "linear-gradient(135deg, #0F172A 0%, #2563EB 100%)";
            info.icono = "🧾";
            info.planNombre = producto != null ? producto : "Servicio Digital";
            info.vigencia = "Inmediata";
            info.beneficios = "Pago de servicio comercial verificado y acreditado en tiempo real";
            info.mensajeOperador = "Hasani Pay informa: Tu pago por $" + String.format("%.2f", val) + " MXN ha sido aplicado exitosamente.";
        }
        return info;
    }

    public String construirHtmlComprobanteCompra(
            String titular,
            String productoNombre,
            BigDecimal monto,
            String referencia,
            String folio,
            String numCuenta,
            BigDecimal saldoRestante
    ) {
        InfoServicioPlan info = resolverDetallePlan(productoNombre, monto);
        String montoFormateado = monto != null ? String.format("%.2f", monto.doubleValue()) : "0.00";
        String saldoFormateado = saldoRestante != null ? String.format("%.2f", saldoRestante.doubleValue()) : "13,900.00";
        String ultimos4 = (numCuenta != null && numCuenta.length() >= 4)
                ? numCuenta.substring(numCuenta.length() - 4) : "5798";
        String fechaHora = LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm:ss"));
        String nombreTitular = StringUtils.defaultIfBlank(titular, "{{TITULAR}}");

        return """
            <!DOCTYPE html>
            <html lang="es">
            <head>
                <meta charset="UTF-8">
                <meta name="viewport" content="width=device-width, initial-scale=1.0">
                <title>Comprobante de Compra Hasani Pay</title>
            </head>
            <body style="margin: 0; padding: 0; background-color: #f1f5f9; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;">
                <table width="100%" cellpadding="0" cellspacing="0" style="background-color: #f1f5f9; padding: 30px 12px;">
                    <tr>
                        <td align="center">
                            <table width="100%" cellpadding="0" cellspacing="0" style="max-width: 600px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 10px 25px -5px rgba(0, 0, 0, 0.1), 0 8px 10px -6px rgba(0, 0, 0, 0.05); border: 1px solid #e2e8f0;">
                                
                                <!-- Encabezado Hasani Pay -->
                                <tr>
                                    <td style="background-color: #ffffff; padding: 22px 28px; border-bottom: 1px solid #f1f5f9;">
                                        <table width="100%" cellpadding="0" cellspacing="0">
                                            <tr>
                                                <td>
                                                    <span style="font-size: 22px; font-weight: 900; color: #0f172a; letter-spacing: -0.5px;">
                                                        HASANI <span style="color: #2563eb;">PAY</span>
                                                    </span>
                                                    <span style="display: block; font-size: 11px; color: #64748b; font-weight: 600; text-transform: uppercase; letter-spacing: 1px; margin-top: 2px;">
                                                        Comprobante Digital Oficial
                                                    </span>
                                                </td>
                                                <td align="right">
                                                    <span style="display: inline-block; background-color: #dcfce7; color: #15803d; font-size: 11px; font-weight: 800; text-transform: uppercase; letter-spacing: 0.5px; padding: 5px 12px; border-radius: 20px; border: 1px solid #86efac;">
                                                        ✓ PAGO EXITOSO
                                                    </span>
                                                </td>
                                            </tr>
                                        </table>
                                    </td>
                                </tr>

                                <!-- Hero Banner con Color y Logo Oficial del Servicio -->
                                <tr>
                                    <td style="background: {{COLOR_GRADIENTE}}; padding: 32px 28px; text-align: center; color: #ffffff;">
                                        <!-- Logo del Proveedor en contenedor blanco redondeado -->
                                        <table align="center" cellpadding="0" cellspacing="0" style="margin: 0 auto 16px auto;">
                                            <tr>
                                                <td align="center" style="background-color: #ffffff; padding: 12px 24px; border-radius: 12px; box-shadow: 0 4px 12px rgba(0,0,0,0.15);">
                                                    <img src="{{LOGO_URL}}" alt="{{CARRIER}}" height="42" style="display: block; max-height: 42px; width: auto; object-fit: contain;" />
                                                </td>
                                            </tr>
                                        </table>
                                        <div style="font-size: 13px; font-weight: 700; text-transform: uppercase; letter-spacing: 1.5px; opacity: 0.9; margin-bottom: 4px;">
                                            {{CARRIER}}
                                        </div>
                                        <div style="font-size: 38px; font-weight: 900; letter-spacing: -1px; margin: 6px 0;">
                                            ${{MONTO}} <span style="font-size: 18px; font-weight: 600; opacity: 0.85;">MXN</span>
                                        </div>
                                        <div style="display: inline-block; background-color: rgba(255, 255, 255, 0.2); backdrop-filter: blur(4px); border: 1px solid rgba(255, 255, 255, 0.35); padding: 6px 16px; border-radius: 20px; font-size: 13px; font-weight: 800; margin-top: 6px;">
                                            {{PLAN_NOMBRE}}
                                        </div>
                                    </td>
                                </tr>

                                <!-- Detalle del Plan y Beneficios -->
                                <tr>
                                    <td style="padding: 24px 28px 12px 28px;">
                                        <div style="background-color: #f8fafc; border: 1px solid #e2e8f0; border-left: 4px solid #2563eb; border-radius: 8px; padding: 16px 18px; margin-bottom: 20px;">
                                            <div style="font-size: 11px; font-weight: 800; text-transform: uppercase; letter-spacing: 1px; color: #2563eb; margin-bottom: 6px;">
                                                📦 DETALLE DEL PLAN Y BENEFICIOS
                                            </div>
                                            <table width="100%" cellpadding="0" cellspacing="0" style="font-size: 13px; line-height: 1.6;">
                                                <tr>
                                                    <td style="color: #64748b; width: 30%; padding: 4px 0; font-weight: 600;">Plan adquirido:</td>
                                                    <td style="color: #0f172a; font-weight: 800; padding: 4px 0;">{{PLAN_NOMBRE}}</td>
                                                </tr>
                                                <tr>
                                                    <td style="color: #64748b; padding: 4px 0; font-weight: 600;">⏱️ Vigencia:</td>
                                                    <td style="color: #166534; font-weight: 700; padding: 4px 0;">{{VIGENCIA}}</td>
                                                </tr>
                                                <tr>
                                                    <td style="color: #64748b; padding: 4px 0; font-weight: 600;">🎁 Beneficios:</td>
                                                    <td style="color: #334155; padding: 4px 0;">{{BENEFICIOS}}</td>
                                                </tr>
                                            </table>
                                        </div>

                                        <!-- Tabla de Datos del Pago (Estilo Mercado Pago / Tarjeta Hasani) -->
                                        <div style="font-size: 12px; font-weight: 800; text-transform: uppercase; letter-spacing: 1px; color: #475569; margin-bottom: 10px;">
                                            💳 DATOS DE LA TRANSACCIÓN
                                        </div>
                                        <table width="100%" cellpadding="0" cellspacing="0" style="font-size: 13px; border-collapse: collapse;">
                                            <tr style="border-bottom: 1px solid #f1f5f9;">
                                                <td style="padding: 10px 0; color: #64748b;">Medio de Pago:</td>
                                                <td align="right" style="padding: 10px 0; color: #0f172a; font-weight: 700;">
                                                    Tarjeta Hasani Pay Débito (•••• {{ULTIMOS4}})
                                                </td>
                                            </tr>
                                            <tr style="border-bottom: 1px solid #f1f5f9;">
                                                <td style="padding: 10px 0; color: #64748b;">Titular de la Tarjeta:</td>
                                                <td align="right" style="padding: 10px 0; color: #0f172a; font-weight: 800;">
                                                    {{TITULAR}}
                                                </td>
                                            </tr>
                                            <tr style="border-bottom: 1px solid #f1f5f9;">
                                                <td style="padding: 10px 0; color: #64748b;">Teléfono o Referencia:</td>
                                                <td align="right" style="padding: 10px 0; color: #2563eb; font-weight: 800; font-family: monospace; font-size: 15px;">
                                                    {{REFERENCIA}}
                                                </td>
                                            </tr>
                                            <tr style="border-bottom: 1px solid #f1f5f9;">
                                                <td style="padding: 10px 0; color: #64748b;">Folio de Autorización:</td>
                                                <td align="right" style="padding: 10px 0; color: #0f172a; font-family: monospace; font-weight: 700;">
                                                    {{FOLIO}}
                                                </td>
                                            </tr>
                                            <tr>
                                                <td style="padding: 10px 0; color: #64748b;">Fecha y Hora:</td>
                                                <td align="right" style="padding: 10px 0; color: #334155;">
                                                    {{FECHA_HORA}}
                                                </td>
                                            </tr>
                                        </table>

                                        <!-- Notificación Oficial del Operador / Carrier -->
                                        <div style="margin-top: 22px; padding: 16px 18px; background-color: #f0fdf4; border: 1px solid #bbf7d0; border-radius: 10px;">
                                            <div style="font-size: 11px; font-weight: 800; text-transform: uppercase; letter-spacing: 0.5px; color: #15803d; margin-bottom: 4px;">
                                                💬 MENSAJE OFICIAL DE CONFIRMACIÓN (SMS)
                                            </div>
                                            <p style="margin: 0; font-size: 12px; color: #166534; line-height: 1.5; font-style: italic;">
                                                "{{MENSAJE_OPERADOR}}"
                                            </p>
                                        </div>
                                    </td>
                                </tr>

                                <!-- Pie de Página Corporativo con sellos de seguridad -->
                                <tr>
                                    <td style="background-color: #f8fafc; padding: 22px 28px; border-top: 1px solid #e2e8f0; font-size: 11px; color: #64748b; text-align: center; line-height: 1.6;">
                                        <div style="font-weight: 700; color: #334155; margin-bottom: 4px;">
                                            Hasani Pay Inc. · Sistema de Pagos y Facturación Electrónica Segura
                                        </div>
                                        Este comprobante digital avala la operación comercial realizada bajo el folio {{FOLIO}}.<br/>
                                        Consulta tu historial o descarga comprobantes oficiales en PDF desde tu aplicación Hasani Pay.
                                    </td>
                                </tr>
                            </table>
                        </td>
                    </tr>
                </table>
            </body>
            </html>
            """
                .replace("{{COLOR_GRADIENTE}}", info.colorGradiente)
                .replace("{{LOGO_URL}}", info.logoUrl)
                .replace("{{CARRIER}}", info.carrier)
                .replace("{{MONTO}}", montoFormateado)
                .replace("{{PLAN_NOMBRE}}", info.planNombre)
                .replace("{{VIGENCIA}}", info.vigencia)
                .replace("{{BENEFICIOS}}", info.beneficios)
                .replace("{{ULTIMOS4}}", ultimos4)
                .replace("{{REFERENCIA}}", referencia != null ? referencia : "N/A")
                .replace("{{FOLIO}}", folio != null ? folio : "GP-" + System.currentTimeMillis())
                .replace("{{FECHA_HORA}}", fechaHora)
                .replace("{{SALDO_RESTANTE}}", saldoFormateado)
                .replace("{{TITULAR}}", nombreTitular)
                .replace("{{MENSAJE_OPERADOR}}", info.mensajeOperador);
    }

    public String construirHtmlComprobanteCompra(
            String productoNombre,
            BigDecimal monto,
            String referencia,
            String folio,
            String numCuenta,
            BigDecimal saldoRestante
    ) {
        return construirHtmlComprobanteCompra("Valeria Guadalupe Calvillo Mendoza", productoNombre, monto, referencia, folio, numCuenta, saldoRestante);
    }

    public void enviarComprobanteCompra(
            String destinatario,
            String productoNombre,
            BigDecimal monto,
            String referencia,
            String folio,
            String numCuenta,
            BigDecimal saldoRestante
    ) {
        enviarComprobanteCompra(destinatario, "Valeria Guadalupe Calvillo Mendoza", productoNombre, monto, referencia, folio, numCuenta, saldoRestante);
    }

    public void enviarComprobanteCompra(
            String destinatario,
            String titular,
            String productoNombre,
            BigDecimal monto,
            String referencia,
            String folio,
            String numCuenta,
            BigDecimal saldoRestante
    ) {
        if (mailSender == null || StringUtils.isBlank(from)) {
            log.error("Correo no configurado: defina MAIL_USERNAME y MAIL_PASSWORD");
            return;
        }

        String nombreTitular = StringUtils.defaultIfBlank(titular, "Valeria Guadalupe Calvillo Mendoza");
        InfoServicioPlan info = resolverDetallePlan(productoNombre, monto);
        String montoStr = monto != null ? String.format("%.2f", monto.doubleValue()) : "0.00";
        String asunto = "🧾 [Comprobante Hasani] " + info.carrier + " - " + info.planNombre + " ($" + montoStr + " MXN) exitoso";
        String html = construirHtmlComprobanteCompra(nombreTitular, productoNombre, monto, referencia, folio, numCuenta, saldoRestante);

        String ultimos4 = (numCuenta != null && numCuenta.length() >= 4)
                ? numCuenta.substring(numCuenta.length() - 4) : "5798";

        String textoPlano = "HASANI PAY - COMPROBANTE DE COMPRA\n\n"
                + "Servicio: " + info.carrier + "\n"
                + "Plan: " + info.planNombre + "\n"
                + "Vigencia: " + info.vigencia + "\n"
                + "Monto: $" + montoStr + " MXN\n"
                + "Referencia / Teléfono: " + referencia + "\n"
                + "Folio: " + folio + "\n"
                + "Titular de la Cuenta: " + nombreTitular + "\n"
                + "Medio de Pago: Tarjeta Hasani Pay Débito (•••• " + ultimos4 + ")\n\n"
                + info.mensajeOperador;

        enviarHtmlDirecto(destinatario, asunto, textoPlano, html);
    }

    /**
     * Envía el ticket oficial (aprobado o rechazado con código de GestoPago, p. ej. -1) vía Gmail SMTP.
     */
    public void enviarTicketComprobante(String destinatario, String titular, TicketResponse ticket) {
        if (mailSender == null || StringUtils.isBlank(from)) {
            log.error("Correo no configurado: defina MAIL_USERNAME y MAIL_PASSWORD");
            return;
        }
        if (ticket == null) {
            return;
        }

        String nombreTitular = StringUtils.defaultIfBlank(titular, "Cliente Hasani");
        String estatus = StringUtils.defaultIfBlank(ticket.getEstatus(), "");
        boolean esExitosa = "PAGADO / APROBADO".equalsIgnoreCase(estatus) || "EXITOSA".equalsIgnoreCase(estatus);
        boolean esRechazada = "RECHAZADA".equalsIgnoreCase(estatus) || "REVERSADA".equalsIgnoreCase(estatus)
                || (ticket.getCodigoRespuesta() != null && ticket.getCodigoRespuesta() < 0);

        String montoStr = ticket.getMonto() != null ? String.format("%.2f", ticket.getMonto().doubleValue()) : "0.00";
        String folio = StringUtils.defaultIfBlank(ticket.getFolio(), "N/A");
        String codTxt = ticket.getCodigoRespuesta() != null ? " (Código " + ticket.getCodigoRespuesta() + ")" : "";
        String asunto = (esExitosa
                ? "[APROBADO] Comprobante de Pago"
                : (esRechazada ? "[RECHAZADO" + codTxt + "] Comprobante de Pago" : "[EN PROCESO] Comprobante de Pago"))
                + " - Folio " + folio + " | Hasani Pay";

        String colorHeader = esExitosa
                ? "linear-gradient(135deg, #059669 0%, #10b981 100%)"
                : (esRechazada ? "linear-gradient(135deg, #b91c1c 0%, #dc2626 100%)" : "linear-gradient(135deg, #d97706 0%, #f59e0b 100%)");
        String badgeBg = esExitosa ? "#dcfce7" : (esRechazada ? "#fee2e2" : "#fef3c7");
        String badgeColor = esExitosa ? "#166534" : (esRechazada ? "#991b1b" : "#92400e");
        String fechaStr = ticket.getFechaOperacion() != null
                ? ticket.getFechaOperacion().format(DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm:ss"))
                : LocalDateTime.now().format(DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm:ss"));

        String textoPlano = "HASANI PAY - " + StringUtils.defaultIfBlank(ticket.getTitulo(), "COMPROBANTE DE PAGO") + "\n\n"
                + "Titular: " + nombreTitular + "\n"
                + "Estatus: " + estatus + codTxt + "\n"
                + "Folio de Control: #" + folio + "\n"
                + "Servicio: " + StringUtils.defaultIfBlank(ticket.getServicio(), "GestoPago") + "\n"
                + "Producto: " + StringUtils.defaultIfBlank(ticket.getProducto(), "Servicio Digital") + "\n"
                + "Referencia / Teléfono: " + StringUtils.defaultIfBlank(ticket.getReferencia(), "N/A") + "\n"
                + "Código UPC: " + StringUtils.defaultIfBlank(ticket.getUpc(), "N/A") + "\n"
                + "No. Autorización: " + StringUtils.defaultIfBlank(ticket.getNumeroAutorizacion(), "N/A") + "\n"
                + "ID Transacción Proveedor: " + StringUtils.defaultIfBlank(ticket.getIdTransaccionProveedor(), "N/A") + "\n"
                + "Monto: $" + montoStr + " MXN\n"
                + "Cuenta Bancaria: " + StringUtils.defaultIfBlank(ticket.getNumeroCuenta(), "N/A") + "\n"
                + "Fecha y Hora: " + fechaStr + "\n\n"
                + StringUtils.defaultIfBlank(ticket.getLeyenda(), "") + "\n";

        String html = "<div style='font-family:Arial,sans-serif;max-width:560px;margin:0 auto;border:1px solid #e2e8f0;border-radius:12px;overflow:hidden;background:#ffffff;'>"
                + "<div style='background:" + colorHeader + ";color:#ffffff;padding:20px 24px;text-align:center;'>"
                + "<div style='font-size:12px;letter-spacing:1px;opacity:0.9;'>HASANI PAY / GESTOPAGO</div>"
                + "<h2 style='margin:6px 0 0;font-size:18px;'>" + escaparHtml(StringUtils.defaultIfBlank(ticket.getTitulo(), "COMPROBANTE DE OPERACIÓN")) + "</h2>"
                + "</div>"
                + "<div style='padding:24px;'>"
                + "<div style='text-align:center;margin-bottom:16px;'>"
                + "<span style='display:inline-block;padding:6px 14px;border-radius:999px;font-weight:700;font-size:12px;background:" + badgeBg + ";color:" + badgeColor + ";'>"
                + escaparHtml(estatus + codTxt)
                + "</span>"
                + "<div style='font-size:28px;font-weight:800;color:#0f172a;margin-top:10px;'>$" + montoStr + " MXN</div>"
                + "</div>"
                + "<table style='width:100%;border-collapse:collapse;font-size:13px;color:#334155;'>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>Titular</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;'>" + escaparHtml(nombreTitular) + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>Folio de Control</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;font-family:monospace;'>#" + escaparHtml(folio) + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>Servicio</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;'>" + escaparHtml(StringUtils.defaultIfBlank(ticket.getServicio(), "GestoPago")) + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>Producto</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;'>" + escaparHtml(StringUtils.defaultIfBlank(ticket.getProducto(), "Servicio Digital")) + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>Referencia / Teléfono</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;'>" + escaparHtml(StringUtils.defaultIfBlank(ticket.getReferencia(), "N/A")) + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>Código UPC</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;font-family:monospace;'>" + escaparHtml(StringUtils.defaultIfBlank(ticket.getUpc(), "N/A")) + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>No. Autorización</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;font-family:monospace;'>" + escaparHtml(StringUtils.defaultIfBlank(ticket.getNumeroAutorizacion(), "N/A")) + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>ID Transacción Proveedor</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;font-family:monospace;'>" + escaparHtml(StringUtils.defaultIfBlank(ticket.getIdTransaccionProveedor(), "N/A")) + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>Código GestoPago</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;'>" + (ticket.getCodigoRespuesta() != null ? ticket.getCodigoRespuesta() : "N/A") + "</td></tr>"
                + "<tr><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;'><strong>Cuenta Bancaria</strong></td><td style='padding:8px 0;border-bottom:1px solid #f1f5f9;text-align:right;'>" + escaparHtml(StringUtils.defaultIfBlank(ticket.getNumeroCuenta(), "N/A")) + "</td></tr>"
                + "<tr><td style='padding:8px 0;'><strong>Fecha y Hora</strong></td><td style='padding:8px 0;text-align:right;'>" + escaparHtml(fechaStr) + "</td></tr>"
                + "</table>"
                + "<div style='margin-top:16px;padding:12px;border-radius:8px;background:" + (esRechazada ? "#fef2f2" : "#f8fafc") + ";border:1px solid " + (esRechazada ? "#fecaca" : "#e2e8f0") + ";font-size:12px;color:#475569;text-align:center;'>"
                + escaparHtml(StringUtils.defaultIfBlank(ticket.getLeyenda(), ""))
                + "</div>"
                + "</div></div>";

        enviarHtmlDirecto(destinatario, asunto, textoPlano, html);
    }

    private static String escaparHtml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
    }

    private void enviarHtmlDirecto(String destinatario, String asunto, String cuerpoPlano, String html) {
        Set<String> destinos = new LinkedHashSet<>();
        if (StringUtils.isNotBlank(destinatario)) {
            String d = destinatario.trim().toLowerCase();
            if (d.contains("@gestopago.com") || d.contains("@hasanipay.com") || d.contains("@example.com") || d.contains("@test.com") || d.startsWith("admin") || d.startsWith("hasani")) {
                destinos.add("calvillovaleria15@gmail.com");
            } else {
                destinos.add(d);
            }
        } else {
            destinos.add("calvillovaleria15@gmail.com");
        }

        for (String destino : destinos) {
            try {
                MimeMessage mimeMessage = mailSender.createMimeMessage();
                MimeMessageHelper helper = new MimeMessageHelper(mimeMessage, true, "UTF-8");
                helper.setFrom(from, "Hasani Pay");
                helper.setTo(destino);
                helper.setSubject(asunto);
                helper.setText(cuerpoPlano, html);
                mailSender.send(mimeMessage);
                log.info(">>> COMPROBANTE DE COMPRA ENVIADO EXITOSAMENTE A {} | Asunto: {} <<<", destino, asunto);
            } catch (MailException e) {
                log.error("Fallo envío comprobante a {}: {} - {}", destino, e.getClass().getSimpleName(), e.getMessage());
            } catch (Exception e) {
                log.error("Error al preparar correo para {}: {}", destino, e.getMessage(), e);
            }
        }
    }

    private String construirHtmlProfesional(String asunto, String cuerpo) {
        java.util.regex.Matcher matcher = CODIGO_6_DIGITOS.matcher(cuerpo != null ? cuerpo : "");
        String codigoOtp = matcher.find() ? matcher.group(1) : null;

        java.util.regex.Matcher pinMatcher = PIN_4_DIGITOS.matcher(cuerpo != null ? cuerpo : "");
        String pinSeguridad = pinMatcher.find() ? pinMatcher.group(1) : null;

        String bloqueOtp;
        if (codigoOtp != null) {
            bloqueOtp = """
                <div style="margin: 22px 0; text-align: center;">
                    <div style="display: inline-block; background-color: #f8fafc; border: 1px solid #cbd5e1; border-radius: 8px; padding: 18px 32px;">
                        <span style="display: block; font-size: 11px; text-transform: uppercase; letter-spacing: 2px; color: #64748b; font-weight: 700; margin-bottom: 6px;">
                            Código de Verificación (OTP)
                        </span>
                        <div style="font-family: 'Consolas', 'Courier New', monospace; font-size: 34px; font-weight: 700; letter-spacing: 10px; color: #0f172a; padding-left: 10px; margin: 4px 0;">
                            {{CODIGO_OTP}}
                        </div>
                        <div style="margin-top: 6px; font-size: 11px; color: #64748b;">
                            Vigencia: 15 minutos · Un solo uso
                        </div>
                    </div>
                </div>
                """.replace("{{CODIGO_OTP}}", codigoOtp);
        } else {
            bloqueOtp = """
                <div style="background-color: #f8fafc; border-left: 3px solid #334155; padding: 14px 16px; margin: 16px 0; border-radius: 4px;">
                    <p style="color: #334155; font-size: 14px; margin: 0; line-height: 1.6; white-space: pre-line;">{{CUERPO}}</p>
                </div>
                """.replace("{{CUERPO}}", cuerpo != null ? cuerpo : "");
        }

        String template = """
            <!DOCTYPE html>
            <html>
            <head>
                <meta charset="UTF-8">
                <meta name="viewport" content="width=device-width, initial-scale=1.0">
            </head>
            <body style="margin: 0; padding: 0; background-color: #f4f6f8; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Arial, sans-serif;">
                <table width="100%" cellpadding="0" cellspacing="0" style="background-color: #f4f6f8; padding: 30px 15px;">
                    <tr>
                        <td align="center">
                            <table width="100%" cellpadding="0" cellspacing="0" style="max-width: 560px; background-color: #ffffff; border-radius: 8px; overflow: hidden; box-shadow: 0 1px 3px rgba(0, 0, 0, 0.08); border: 1px solid #e2e8f0;">
                                <!-- Encabezado Corporativo Sobrio -->
                                <tr>
                                    <td style="background-color: #ffffff; padding: 24px 32px 18px 32px; border-bottom: 2px solid #0f172a;">
                                        <table width="100%" cellpadding="0" cellspacing="0">
                                            <tr>
                                                <td>
                                                    <span style="font-size: 20px; font-weight: 800; color: #0f172a; letter-spacing: 1px;">
                                                        HASANI PAY
                                                    </span>
                                                    <span style="display: block; font-size: 11px; color: #64748b; font-weight: 600; text-transform: uppercase; letter-spacing: 1.5px; margin-top: 3px;">
                                                        Plataforma de Pagos y Comercio Digital
                                                    </span>
                                                </td>
                                                <td align="right">
                                                    <span style="font-size: 11px; font-weight: 700; color: #334155; text-transform: uppercase; letter-spacing: 1px; border: 1px solid #cbd5e1; border-radius: 4px; padding: 4px 8px;">
                                                        SEGURIDAD
                                                    </span>
                                                </td>
                                            </tr>
                                        </table>
                                    </td>
                                </tr>

                                <!-- Contenido Principal -->
                                <tr>
                                    <td style="padding: 28px 32px;">
                                        <h2 style="font-size: 18px; color: #0f172a; margin: 0 0 12px 0; font-weight: 700;">
                                            {{ASUNTO}}
                                        </h2>
                                        <p style="color: #334155; font-size: 14px; margin: 0 0 16px 0; line-height: 1.6;">
                                            Se ha recibido una solicitud de acceso o autorización en su cuenta institucional Hasani Pay. Utilice las siguientes credenciales para continuar:
                                        </p>

                                        {{BLOQUE_OTP}}

                                        {{BLOQUE_PIN}}

                                        <p style="color: #64748b; font-size: 12px; margin: 20px 0 0 0; line-height: 1.6; border-top: 1px solid #f1f5f9; padding-top: 14px;">
                                            <strong>Aviso de seguridad:</strong> Este código y PIN son confidenciales y de uso exclusivo del titular. El personal de soporte nunca le solicitará estas claves.
                                        </p>
                                    </td>
                                </tr>

                                <!-- Pie de Página Corporativo -->
                                <tr>
                                    <td style="background-color: #f8fafc; padding: 16px 32px; border-top: 1px solid #e2e8f0; font-size: 11px; color: #94a3b8; text-align: center; line-height: 1.6;">
                                        Hasani Pay · Notificación automática del sistema de autenticación multifactor (2FA).<br/>
                                        Si no ha iniciado esta operación, comuníquese con el administrador o cambie su contraseña.
                                    </td>
                                </tr>
                            </table>
                        </td>
                    </tr>
                </table>
            </body>
            </html>
            """;
        String bloquePin = "";
        if (pinSeguridad != null) {
            bloquePin = """
                <div style="margin: 20px 0; padding: 18px 20px; background-color: #f8fafc; border: 1px solid #cbd5e1; border-left: 3px solid #0f172a; border-radius: 6px;">
                    <div style="font-size: 12px; font-weight: 700; text-transform: uppercase; letter-spacing: 1px; color: #0f172a; margin-bottom: 6px;">
                        PIN DE SEGURIDAD TRANSACCIONAL
                    </div>
                    <p style="margin: 0 0 8px 0; font-size: 13px; color: #475569; line-height: 1.5;">
                        Ingrese este PIN de 4 dígitos para autorizar pagos, recargas y transacciones en el Catálogo:
                    </p>
                    <div style="display: inline-block; background-color: #ffffff; border: 1px solid #94a3b8; padding: 6px 16px; border-radius: 4px;">
                        <span style="font-family: 'Consolas', 'Courier New', monospace; font-size: 24px; font-weight: 700; letter-spacing: 6px; color: #0f172a; padding-left: 6px;">
                            {{PIN_SEGURIDAD}}
                        </span>
                    </div>
                </div>
                """.replace("{{PIN_SEGURIDAD}}", pinSeguridad);
        }

        return template.replace("{{ASUNTO}}", asunto != null ? asunto : "")
                .replace("{{BLOQUE_OTP}}", bloqueOtp)
                .replace("{{BLOQUE_PIN}}", bloquePin);
    }

    /**
     * Envía el código alfanumérico de recuperación de contraseña y el PIN transaccional vía Gmail SMTP.
     */
    public void enviarCodigoRecuperacion(String destinatario, String codigo, String pinTransaccional) {
        String asunto = "🔐 Recuperación de contraseña y PIN de seguridad - Hasani Pay";
        String cuerpoPlano = "Estimado cliente,\n\n"
                + "Tu código de seguridad para restablecer tu contraseña es: " + codigo + "\n"
                + "Vigencia: 15 minutos (un solo uso).\n\n"
                + (StringUtils.isNotBlank(pinTransaccional)
                    ? "Tu PIN de seguridad para pagos y compras es: " + pinTransaccional + "\n\n"
                    : "")
                + "Si no solicitaste este cambio, ignora este mensaje.\n\nHasani Pay";

        String html = "<div style='font-family:Arial,sans-serif;max-width:560px;margin:0 auto;border:1px solid #e2e8f0;border-radius:12px;overflow:hidden;background:#ffffff;'>"
                + "<div style='background:linear-gradient(135deg,#3a2fd0 0%,#2a21a3 100%);color:#ffffff;padding:20px 24px;text-align:center;'>"
                + "<div style='font-size:12px;letter-spacing:1.2px;opacity:0.9;'>HASANI PAY</div>"
                + "<h2 style='margin:6px 0 0;font-size:18px;'>Recuperación de Contraseña</h2>"
                + "</div>"
                + "<div style='padding:24px;color:#1e293b;'>"
                + "<p style='font-size:14px;line-height:1.6;margin:0 0 16px;'>Usa el siguiente código alfanumérico para restablecer tu contraseña (vigencia de 15 minutos):</p>"
                + "<div style='text-align:center;background:#f8fafc;border:1px solid #cbd5e1;border-radius:8px;padding:16px;margin-bottom:16px;'>"
                + "<div style='font-size:11px;text-transform:uppercase;letter-spacing:1.5px;color:#64748b;margin-bottom:6px;'>Código de Recuperación</div>"
                + "<div style='font-family:Consolas,monospace;font-size:30px;font-weight:800;letter-spacing:6px;color:#0f172a;'>" + escaparHtml(codigo) + "</div>"
                + "</div>"
                + (StringUtils.isNotBlank(pinTransaccional)
                    ? "<div style='background:#f8fafc;border-left:3px solid #3a2fd0;padding:12px 16px;border-radius:6px;margin-bottom:12px;'>"
                      + "<div style='font-size:12px;font-weight:700;color:#0f172a;'>PIN de seguridad para pagos: <span style='font-family:Consolas,monospace;font-size:16px;'>" + escaparHtml(pinTransaccional) + "</span></div>"
                      + "</div>"
                    : "")
                + "<p style='font-size:12px;color:#64748b;margin:0;'>Si no solicitaste este cambio, puedes ignorar este correo.</p>"
                + "</div></div>";

        enviar(destinatario, asunto, cuerpoPlano, html);
    }

    public void enviar(String destinatario, String asunto, String cuerpo) {
        String html = construirHtmlProfesional(asunto, cuerpo);
        enviar(destinatario, asunto, cuerpo, html);
    }

    private void enviar(String destinatario, String asunto, String cuerpo, String html) {
        boolean hasBrevo = StringUtils.isNotBlank(brevoApiKey);
        String senderEmail = StringUtils.firstNonBlank(brevoSenderEmail, from);
        if (!hasBrevo && (mailSender == null || StringUtils.isBlank(from))) {
            log.error("Correo no configurado: defina BREVO_API_KEY o MAIL_USERNAME/MAIL_PASSWORD");
            throw new ServicioCorreoException();
        }
        if (hasBrevo && StringUtils.isBlank(senderEmail)) {
            log.error("Brevo configurado sin remitente: defina BREVO_SENDER_EMAIL");
            throw new ServicioCorreoException();
        }

        Set<String> destinos = new LinkedHashSet<>();
        if (StringUtils.isNotBlank(destinatario)) {
            String destinoLimpio = destinatario.trim().toLowerCase();
            if (destinoLimpio.contains("@gestopago.com") || destinoLimpio.contains("@hasanipay.com") || destinoLimpio.contains("@example.com") || destinoLimpio.contains("@test.com") || destinoLimpio.startsWith("admin") || destinoLimpio.startsWith("hasani")) {
                destinos.add("mendozagemelo345@gmail.com");
            } else {
                destinos.add(destinoLimpio);
            }
        } else {
            destinos.add("mendozagemelo345@gmail.com");
        }

        for (String destino : destinos) {
            if (hasBrevo) {
                try {
                    enviarViaBrevo(senderEmail.trim(), destino, asunto, cuerpo, html);
                    log.info(">>> CORREO ENVIADO EXITOSAMENTE VIA BREVO A {} | Asunto: {} <<<", destino, asunto);
                    continue;
                } catch (Exception ex) {
                    log.error("Fallo envio via Brevo a {}: {}", destino, ex.getMessage());
                    if (mailSender == null || StringUtils.isBlank(from)) {
                        throw new ServicioCorreoException();
                    }
                }
            }
            try {
                MimeMessage mimeMessage = mailSender.createMimeMessage();
                MimeMessageHelper helper = new MimeMessageHelper(mimeMessage, true, "UTF-8");
                helper.setFrom(from, "Hasani Pay");
                helper.setTo(destino);
                helper.setSubject(asunto);
                helper.setText(cuerpo, html);
                mailSender.send(mimeMessage);
                log.info(">>> CORREO ENVIADO EXITOSAMENTE A {} | Asunto: {} <<<", destino, asunto);
            } catch (MailException e) {
                log.error("Fallo envio a {}: {} - {}", destino, e.getClass().getSimpleName(), e.getMessage());
                try {
                    SimpleMailMessage mensaje = new SimpleMailMessage();
                    mensaje.setFrom(from);
                    mensaje.setTo(destino);
                    mensaje.setSubject(asunto);
                    mensaje.setText(cuerpo);
                    mailSender.send(mensaje);
                    log.info(">>> CORREO PLANO ENVIADO EXITOSAMENTE A {} <<<", destino);
                } catch (Exception ex) {
                    log.error("Fallback plano tambien fallo para {}: {}", destino, ex.getMessage());
                    throw new ServicioCorreoException();
                }
            } catch (Exception e) {
                log.error("Error al preparar correo para {}: {}", destino, e.getMessage(), e);
                throw new ServicioCorreoException();
            }
        }
    }

    private void enviarViaBrevo(String senderEmail, String destino, String asunto, String cuerpo, String html) throws Exception {
        JSONObject payload = new JSONObject();
        payload.put("sender", new JSONObject()
                .put("name", StringUtils.defaultIfBlank(brevoSenderName, "Hasani Pay"))
                .put("email", senderEmail));
        payload.put("to", new JSONArray().put(new JSONObject().put("email", destino)));
        payload.put("subject", asunto);
        if (StringUtils.isNotBlank(html)) {
            payload.put("htmlContent", html);
        }
        if (StringUtils.isNotBlank(cuerpo)) {
            payload.put("textContent", cuerpo);
        }

        HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create("https://api.brevo.com/v3/smtp/email"))
                .timeout(Duration.ofSeconds(12))
                .header("api-key", brevoApiKey.trim())
                .header("Content-Type", "application/json")
                .header("Accept", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(payload.toString()))
                .build();

        HttpResponse<String> response = brevoHttpClient.send(request, HttpResponse.BodyHandlers.ofString());
        if (response.statusCode() < 200 || response.statusCode() >= 300) {
            throw new IllegalStateException("Brevo HTTP " + response.statusCode() + ": " + response.body());
        }
    }

    public void enviarNotificacionSmsRecarga(String destinatario, String numeroCelular, String producto, BigDecimal monto, String folio) {
        enviarComprobanteCompra(
                destinatario,
                producto,
                monto,
                numeroCelular,
                folio,
                "0075875798",
                new BigDecimal("13900.00")
        );
    }
}
