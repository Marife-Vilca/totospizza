import { ChangeDetectionStrategy, Component, DestroyRef, inject, input, output, signal } from '@angular/core';
import { NgTemplateOutlet } from '@angular/common';
import { RouterLink } from '@angular/router';
import { CalendarDays, LucideAngularModule, Menu } from 'lucide-angular';
import { PanelCabeceraService } from '../../core/services/panel-cabecera.service';
import { CampanaNotificaciones } from '../../shared/components/campana-notificaciones/campana-notificaciones';

const FECHA_BARRA = new Intl.DateTimeFormat('es-PE', {
  weekday: 'short',
  day: '2-digit',
  month: 'short',
  hour: '2-digit',
  minute: '2-digit',
  timeZone: 'America/Lima',
});

/**
 * Barra superior fija del panel: título de la sección, acciones de la página,
 * fecha en vivo, campana de notificaciones y logo de la marca.
 * El perfil y "Cerrar sesión" están en el menú lateral.
 */
@Component({
  selector: 'app-topbar',
  imports: [LucideAngularModule, NgTemplateOutlet, RouterLink, CampanaNotificaciones],
  templateUrl: './topbar.html',
  styleUrl: './topbar.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class Topbar {
  readonly title = input('');
  readonly subtitle = input('');
  readonly showMenuButton = input(true);
  readonly menuToggle = output<void>();

  protected readonly cabecera = inject(PanelCabeceraService);
  protected readonly fecha = signal(FECHA_BARRA.format(new Date()));

  protected readonly MenuIcon = Menu;
  protected readonly CalendarIcon = CalendarDays;

  constructor() {
    const reloj = setInterval(() => this.fecha.set(FECHA_BARRA.format(new Date())), 30_000);
    inject(DestroyRef).onDestroy(() => clearInterval(reloj));
  }
}
