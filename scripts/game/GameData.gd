class_name GameData
extends RefCounted

static func characters() -> Array:
	return [
		{
			"id": "ada-graves",
			"name": "Adele Moreau",
			"archetype": "Sherif",
			"gender": "female",
			"silhouette": "Manteau long, badge brillant, chapeau droit",
			"color": Color("#d9a441"),
			"avatar": "AM",
			"image_path": "res://assets/images/characters/ada_graves.png",
			"pose_slug": "adele_moreau"
		},
		{
			"id": "elias-reed",
			"name": "Emile Renard",
			"archetype": "Ancien adjoint",
			"gender": "male",
			"silhouette": "Gilet use, moustache, posture solide",
			"color": Color("#3f8fc6"),
			"avatar": "ER",
			"image_path": "res://assets/images/characters/elias_reed.png",
			"pose_slug": "emile_renard"
		},
		{
			"id": "silas-crow",
			"name": "Bastien Corbeau",
			"archetype": "Hors-la-loi charmeur",
			"gender": "male",
			"silhouette": "Cape courte, sourire en coin, foulard rouge",
			"color": Color("#c94b3f"),
			"avatar": "BC",
			"image_path": "res://assets/images/characters/silas_crow.png",
			"pose_slug": "bastien_corbeau"
		},
		{
			"id": "victor-knox",
			"name": "Victor Knox",
			"archetype": "Bandit masque",
			"gender": "male",
			"silhouette": "Chapeau bas, masque sombre, veste ajustee",
			"color": Color("#a64c76"),
			"avatar": "VK",
			"image_path": "res://assets/images/characters/victor_knox.png",
			"pose_slug": "victor_knox"
		},
		{
			"id": "noah-bell",
			"name": "Noe Bellamy",
			"archetype": "Citoyen nerveux",
			"gender": "male",
			"silhouette": "Epaules rentrees, bretelles, regard inquiet",
			"color": Color("#c7b37f"),
			"avatar": "NB",
			"image_path": "res://assets/images/characters/noah_bell.png",
			"pose_slug": "noe_bellamy"
		},
		{
			"id": "milo-vance",
			"name": "Malo Vance",
			"archetype": "Joueur de cartes",
			"gender": "male",
			"silhouette": "Manches retroussees, cartes cachees, sourire calme",
			"color": Color("#5fa36b"),
			"avatar": "MV",
			"image_path": "res://assets/images/characters/milo_vance.png",
			"pose_slug": "malo_vance"
		},
		{
			"id": "iris-vale",
			"name": "Iris Valois",
			"archetype": "Docteure itinerante",
			"gender": "female",
			"silhouette": "Sac medical, manteau teal, posture precise",
			"color": Color("#33a0a5"),
			"avatar": "IV",
			"image_path": "res://assets/images/characters/iris_vale.png",
			"pose_slug": "iris_valois"
		},
		{
			"id": "tom-hale",
			"name": "Thomas Hale",
			"archetype": "Rancher",
			"gender": "male",
			"silhouette": "Large chapeau, veste de travail, bottes lourdes",
			"color": Color("#a87345"),
			"avatar": "TH",
			"image_path": "res://assets/images/characters/tom_hale.png",
			"pose_slug": "thomas_hale"
		},
		{
			"id": "livia-hart",
			"name": "Livia Hart",
			"archetype": "Chanteuse de saloon",
			"gender": "female",
			"silhouette": "Robe de scene, veste elegante, posture theatrale",
			"color": Color("#8e58c4"),
			"avatar": "LH",
			"image_path": "res://assets/images/characters/livia_hart.png",
			"pose_slug": "livia_hart"
		},
		{
			"id": "sam-flint",
			"name": "Samuel Flint",
			"archetype": "Prospecteur silencieux",
			"gender": "male",
			"silhouette": "Sac de toile, barbe courte, regard ferme",
			"color": Color("#7f8792"),
			"avatar": "SF",
			"image_path": "res://assets/images/characters/sam_flint.png",
			"pose_slug": "samuel_flint"
		}
	]

static func role_deck() -> Array:
	return ["Sherif", "Hors-la-loi", "Hors-la-loi", "Citoyen", "Citoyen", "Citoyen"]

static func achievements() -> Array:
	return [
		{"id": "first_duel_win", "name": "Premier duel gagne"},
		{"id": "clean_sheriff", "name": "Sherif sans erreur"},
		{"id": "outlaws_win", "name": "Hors-la-loi victorieux"},
		{"id": "citizens_win", "name": "Citoyens victorieux"},
		{"id": "double_elimination", "name": "Double elimination"}
	]
