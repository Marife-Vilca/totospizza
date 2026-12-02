import { ChangeDetectionStrategy, Component, DestroyRef, computed, inject, input, output, signal } from '@angular/core';
import { RouterLink } from '@angular/router';
import {
  Award,
  Check,
  Flame,
  Info,
  Leaf,
  LoaderCircle,
  LucideAngularModule,
  Milk,
  MilkOff,
  Nut,
  Pizza,
  Plus,
  Star,
  Tag,
  Wheat,
  type LucideIconData,
} from 'lucide-angular';
import { finalize } from 'rxjs';
import type { EtiquetaResponse, ProductoResumenResponse } from '../../../core/models/api';
import { AgregarRapidoService } from '../../../core/services/agregar-rapido.service';
import { nombreCorto } from '../../../core/utils/etiquetas';
import { formatearSoles } from '../../../core/utils/money';
import { imagenDeProducto } from '../../../core/utils/producto-imagen';

type TonoInsignia = 'gluten' | 'lacteos' | 'frutos' | 'picante' | 'vegetal' | 'neutro';

interface Insignia {
  readonly texto: string;
  readonly icono: LucideIconData;
  readonly tono: TonoInsignia;
}

/** Ícono y color de cada etiqueta conocida; las nuevas que cree el admin usan el estilo neutro. */
const ESTILO_ETIQUETA: Readonly<Record<string, Pick<Insignia, 'icono' | 'tono'>>> = {
  'contiene-gluten': { icono: Wheat, tono: 'gluten' },
  'contiene-lacteos': { icono: Milk, tono: 'lacteos' },
  'contiene-frutos-secos': { icono: Nut, tono: 'frutos' },
  picante: { icono: Flame, tono: 'picante' },
  vegetariana: { icono: Leaf, tono: 'vegetal' },
  'sin-lacteos': { icono: MilkOff, tono: 'vegetal' },
};

const MAX_INSIGNIAS = 4;
const MS_CONFIRMACION = 1600;

function aInsignia(etiqueta: EtiquetaResponse): Insignia {
  const estilo = ESTILO_ETIQUETA[etiqueta.slug] ?? { icono: Tag, tono: 'neutro' as const };
  return { texto: nombreCorto(etiqueta), ...estilo };
}

/**
 * Tarjeta de producto del menú: foto con zoom al pasar el mouse, calificación, alérgenos visibles
 * y botón "Agregar" que se expande y confirma con una animación.
 */
@Component({
  selector: 'app-product-card',
  imports: [RouterLink, LucideAngularModule],
  templateUrl: './product-card.html',
  styleUrl: './product-card.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
  host: { '[class.es-lista]': "vista() === 'lista'", '[class.es-mini]': "vista() === 'mini'" },
})
export class ProductCard {
  private readonly agregarRapido = inject(AgregarRapidoService);
  private readonly destroyRef = inject(DestroyRef);

  readonly producto = input.required<ProductoResumenResponse>();
  /** grilla y lista: menú. mini: fila compacta (foto, nombre, precio y +), por ejemplo en el carrito. */
  readonly vista = input<'grilla' | 'lista' | 'mini'>('grilla');
  readonly tamanoSugerido = input<number | null>(null);
  readonly conInfo = input(false);
  readonly informacion = output<ProductoResumenResponse>();

  protected readonly imagen = computed(() => imagenDeProducto(this.producto()));
  protected readonly precio = computed(() => formatearSoles(this.producto().precioDesde));
  protected readonly insignias = computed(() => this.producto().etiquetas.slice(0, MAX_INSIGNIAS).map(aInsignia));
  protected readonly calificacion = computed(() => {
    const { calificacionPromedio, totalResenas } = this.producto();
    return calificacionPromedio && totalResenas ? { nota: calificacionPromedio.toFixed(1), total: totalResenas } : null;
  });

  protected readonly ocupado = signal(false);
  protected readonly agregado = signal(false);

  protected readonly PizzaIcon = Pizza;
  protected readonly InfoIcon = Info;
  protected readonly PlusIcon = Plus;
  protected readonly CheckIcon = Check;
  protected readonly LoadingIcon = LoaderCircle;
  protected readonly StarIcon = Star;
  protected readonly FavoriteIcon = Award;

  protected verInformacion(): void {
    this.informacion.emit(this.producto());
  }

  protected agregar(): void {
    if (this.ocupado()) return;
    const { slug, nombre } = this.producto();
    this.ocupado.set(true);
    this.agregarRapido
      .agregar(slug, nombre)
      .pipe(finalize(() => this.ocupado.set(false)))
      .subscribe({
        next: (resultado) => {
          if (resultado !== 'agregado') return;
          this.agregado.set(true);
          const espera = setTimeout(() => this.agregado.set(false), MS_CONFIRMACION);
          this.destroyRef.onDestroy(() => clearTimeout(espera));
        },
        error: () => undefined,
      });
  }
}
