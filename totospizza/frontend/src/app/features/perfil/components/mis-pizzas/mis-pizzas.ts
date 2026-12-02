import { ChangeDetectionStrategy, Component, computed, inject, signal } from '@angular/core';
import { rxResource } from '@angular/core/rxjs-interop';
import { RouterLink } from '@angular/router';
import { Check, LoaderCircle, LucideAngularModule, Pencil, Plus } from 'lucide-angular';
import { finalize } from 'rxjs';
import type { PizzaPersonalizadaResponse } from '../../../../core/models/api';
import { ClienteApi } from '../../../../core/services/api/cliente.api';
import { CartService } from '../../../../core/services/cart.service';
import { ToastService } from '../../../../core/services/toast.service';
import { formatearSoles } from '../../../../core/utils/money';
import { IMAGEN_PIZZA_PERSONALIZADA } from '../../../../core/utils/producto-imagen';

/** Cuántas pizzas distintas se muestran (las más recientes). */
const MAX_PIZZAS = 6;

interface PizzaGuardada {
  readonly id: number;
  readonly nombre: string;
  readonly detalle: string;
  readonly precio: number;
}

/**
 * "Mis pizzas": las pizzas que el cliente armó antes, para pedirlas otra vez tal cual
 * o abrirlas en "Arma tu pizza" y cambiarles algo.
 */
@Component({
  selector: 'app-mis-pizzas',
  imports: [RouterLink, LucideAngularModule],
  templateUrl: './mis-pizzas.html',
  styleUrl: './mis-pizzas.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class MisPizzas {
  private readonly api = inject(ClienteApi);
  private readonly cart = inject(CartService);
  private readonly toast = inject(ToastService);

  protected readonly recurso = rxResource({
    stream: () => this.api.pizzasPersonalizadas(),
  });

  protected readonly pizzas = computed(() => sinRepetidas(this.recurso.value() ?? []).slice(0, MAX_PIZZAS));
  protected readonly agregando = signal<number | null>(null);
  protected readonly agregada = signal<number | null>(null);

  protected readonly imagen = IMAGEN_PIZZA_PERSONALIZADA;
  protected readonly soles = formatearSoles;
  protected readonly PlusIcon = Plus;
  protected readonly EditIcon = Pencil;
  protected readonly CheckIcon = Check;
  protected readonly LoadingIcon = LoaderCircle;

  protected pedirOtraVez(pizza: PizzaGuardada): void {
    if (this.agregando() !== null) return;
    this.agregando.set(pizza.id);
    this.cart
      .agregar(
        { pizzaPersonalizadaId: pizza.id, cantidad: 1 },
        { nombre: pizza.nombre, slug: null, precioUnitario: pizza.precio, imagenUrl: this.imagen, detalle: pizza.detalle },
      )
      .pipe(finalize(() => this.agregando.set(null)))
      .subscribe({
        next: () => {
          this.agregada.set(pizza.id);
          this.toast.success('Agregada al carrito', pizza.nombre);
          setTimeout(() => this.agregada.set(null), 1800);
        },
        error: () => undefined,
      });
  }

}

/**
 * Cada vez que se agrega o edita una pizza se guarda una nueva (los pedidos antiguos no cambian),
 * así que la misma receta puede repetirse: se muestra solo la más reciente de cada una.
 */
function sinRepetidas(pizzas: readonly PizzaPersonalizadaResponse[]): readonly PizzaGuardada[] {
  const vistas = new Set<string>();
  const resultado: PizzaGuardada[] = [];
  for (const p of [...pizzas].sort((a, b) => b.id - a.id)) {
    const ingredientes = p.ingredientes.map((i) => i.ingredienteId).sort((a, b) => a - b);
    const firma = [p.nombre, p.tamano.id, p.tipoMasa.id, ...ingredientes].join('|');
    if (vistas.has(firma)) continue;
    vistas.add(firma);
    resultado.push({
      id: p.id,
      nombre: p.nombre || 'Mi pizza',
      detalle: [p.tamano.nombre, p.tipoMasa.nombre, ...p.ingredientes.map((i) => i.nombre)].join(', '),
      precio: p.precioTotal,
    });
  }
  return resultado;
}
