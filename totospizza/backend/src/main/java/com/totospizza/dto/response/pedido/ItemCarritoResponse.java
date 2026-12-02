package com.totospizza.dto.response.pedido;

import java.math.BigDecimal;
import java.util.List;

/**
 * Ítem del carrito. {@code pizzaPersonalizadaId} solo viene en las pizzas armadas por el cliente:
 * el frontend lo usa para abrir "Arma tu pizza" con esa pizza y editarla.
 */
public record ItemCarritoResponse(
        Long id,
        String nombre,
        String descripcion,
        String imagenUrl,
        Long pizzaPersonalizadaId,
        String tamano,
        String tipoMasa,
        Integer cantidad,
        BigDecimal precioUnitario,
        BigDecimal subtotal,
        String notas,
        List<AdicionalResponse> adicionales
) {
}
