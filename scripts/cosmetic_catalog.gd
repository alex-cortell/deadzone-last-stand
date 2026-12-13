extends RefCounted
class_name CosmeticCatalog

const ITEMS: Array[Dictionary] = [
	{"id": "standard_outfit", "name": "FIELD STANDARD", "slot": "outfit", "collection": "BASTION ISSUE", "rarity": "common", "price": 0, "description": "Uniforme de servicio del personal del Bastion.", "visual": "field"},
	{"id": "standard_parachute", "name": "STANDARD CANOPY", "slot": "parachute", "collection": "BASTION ISSUE", "rarity": "common", "price": 0, "description": "Paracaidas de despliegue reglamentario.", "visual": "field"},
	{"id": "standard_gloves", "name": "FIELD GLOVES", "slot": "gloves", "collection": "BASTION ISSUE", "rarity": "common", "price": 0, "description": "Guantes de trabajo reforzados.", "visual": "field"},
	{"id": "standard_boots", "name": "FIELD BOOTS", "slot": "boots", "collection": "BASTION ISSUE", "rarity": "common", "price": 0, "description": "Botas de patrulla del Bastion.", "visual": "field"},
	{"id": "ghost_signal_outfit", "name": "GHOST SIGNAL / RELAY", "slot": "outfit", "collection": "GHOST SIGNAL", "rarity": "rare", "price": 120, "description": "Capa de interferencia, placa de antena y faldon de radio para operaciones de enlace.", "visual": "ghost_signal"},
	{"id": "iron_recon_outfit", "name": "IRON RECON / PATHFINDER", "slot": "outfit", "collection": "IRON RECON", "rarity": "uncommon", "price": 100, "description": "Portaplacas ligero, equipo de reconocimiento y paneles de movilidad.", "visual": "iron_recon"},
	{"id": "hazard_control_outfit", "name": "HAZARD CONTROL / CONTAINMENT", "slot": "outfit", "collection": "HAZARD CONTROL", "rarity": "epic", "price": 140, "description": "Sobrecapa de contencion, sellos industriales y bandas de alta visibilidad.", "visual": "hazard_control"},
	{"id": "ghost_signal_helmet", "name": "GHOST SIGNAL / RECEIVER", "slot": "helmet", "collection": "GHOST SIGNAL", "rarity": "rare", "price": 35, "description": "Casco de enlace con visor de baja firma.", "visual": "ghost_signal"},
	{"id": "signal_filter_mask", "name": "SIGNAL FILTER", "slot": "mask", "collection": "GHOST SIGNAL", "rarity": "uncommon", "price": 25, "description": "Mascara filtrante con dos cartuchos de radiofrecuencia.", "visual": "ghost_signal"},
	{"id": "relay_backpack", "name": "RELAY PACK / M2", "slot": "backpack", "collection": "GHOST SIGNAL", "rarity": "rare", "price": 40, "description": "Mochila compacta con baliza de comunicaciones.", "visual": "ghost_signal"},
	{"id": "reinforced_gloves", "name": "BREACHER GLOVES", "slot": "gloves", "collection": "IRON RECON", "rarity": "uncommon", "price": 20, "description": "Guantes con proteccion rigida en nudillos y palma.", "visual": "iron_recon"},
	{"id": "breach_boots", "name": "BREACH BOOTS / MK II", "slot": "boots", "collection": "IRON RECON", "rarity": "uncommon", "price": 25, "description": "Botas de suela industrial con puntera reforzada.", "visual": "iron_recon"},
	{"id": "cold_receiver_skin", "name": "COLD RECEIVER", "slot": "weapon_skin", "collection": "GHOST SIGNAL", "rarity": "rare", "price": 45, "description": "Acabado ceramico mate y marcas de calibracion; no altera el arma.", "visual": "ghost_signal"},
	{"id": "ghost_signal_parachute", "name": "GHOST SIGNAL / STATIC", "slot": "parachute", "collection": "GHOST SIGNAL", "rarity": "rare", "price": 50, "description": "Campana de baja firma con paneles asimetricos.", "visual": "ghost_signal"},
	{"id": "static_contrail", "name": "STATIC WAKE", "slot": "contrail", "collection": "GHOST SIGNAL", "rarity": "uncommon", "price": 35, "description": "Estela corta de particulas de radiofrecuencia.", "visual": "ghost_signal"},
	{"id": "bastion_salute", "name": "BASTION SALUTE", "slot": "gesture", "collection": "BASTION ISSUE", "rarity": "common", "price": 25, "description": "Saludo tactico breve para la sala de espera.", "visual": "field"},
	{"id": "last_signal_celebration", "name": "LAST SIGNAL", "slot": "celebration", "collection": "GHOST SIGNAL", "rarity": "epic", "price": 70, "description": "Celebracion de victoria con gesto de confirmacion de radio.", "visual": "ghost_signal"},
	{"id": "bastion_banner", "name": "NORTH APRON", "slot": "banner", "collection": "BASTION ISSUE", "rarity": "common", "price": 15, "description": "Banner del hangar norte del Bastion.", "visual": "field"},
	{"id": "echo_emblem", "name": "ECHO MARK", "slot": "emblem", "collection": "GHOST SIGNAL", "rarity": "rare", "price": 15, "description": "Insignia de enlace recuperada del Sector 09.", "visual": "ghost_signal"},
	{"id": "relay_title", "name": "RELAY OPERATOR", "slot": "title", "collection": "GHOST SIGNAL", "rarity": "uncommon", "price": 20, "description": "Titulo de perfil para operadores de comunicaciones.", "visual": "ghost_signal"}
]

const DEFAULT_EQUIPPED := {
	"outfit": "standard_outfit", "helmet": "standard_helmet", "mask": "standard_mask",
	"backpack": "standard_backpack", "gloves": "standard_gloves", "boots": "standard_boots",
	"weapon_skin": "standard_weapon", "parachute": "standard_parachute",
	"contrail": "standard_contrail", "gesture": "standard_gesture",
	"celebration": "standard_celebration", "banner": "standard_banner",
	"emblem": "standard_emblem", "title": "standard_title"
}


static func all_items() -> Array[Dictionary]:
	return ITEMS.duplicate(true)


static func find_item(cosmetic_id: String) -> Dictionary:
	for item: Dictionary in ITEMS:
		if str(item.id) == cosmetic_id:
			return item.duplicate(true)
	return {}


static func items_for_slot(slot: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in ITEMS:
		if str(item.slot) == slot:
			result.append(item.duplicate(true))
	return result


static func starter_items() -> Array[String]:
	return ["standard_outfit", "standard_parachute", "standard_gloves", "standard_boots"]
