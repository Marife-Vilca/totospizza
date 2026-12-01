package com.totospizza.config;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

class CloudinaryPropertiesTest {

    @Test
    void sinUrlUsaDiscoLocal() {
        assertThat(new CloudinaryProperties("", "totospizza").habilitado()).isFalse();
        assertThat(new CloudinaryProperties(null, "totospizza").habilitado()).isFalse();
    }

    @Test
    void leeCredencialesDeCloudinaryUrl() {
        CloudinaryProperties propiedades = new CloudinaryProperties("cloudinary://123456789:abc-SECRETO_xyz@mi-nube", "totospizza");

        CloudinaryProperties.Credenciales credenciales = propiedades.credenciales();

        assertThat(propiedades.habilitado()).isTrue();
        assertThat(credenciales.cloudName()).isEqualTo("mi-nube");
        assertThat(credenciales.apiKey()).isEqualTo("123456789");
        assertThat(credenciales.apiSecret()).isEqualTo("abc-SECRETO_xyz");
        assertThat(credenciales.toString()).doesNotContain("abc-SECRETO_xyz");
    }

    @Test
    void rechazaFormatoInvalido() {
        CloudinaryProperties propiedades = new CloudinaryProperties("https://api.cloudinary.com/mi-nube", "totospizza");

        assertThatThrownBy(propiedades::credenciales)
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("cloudinary://");
    }
}
