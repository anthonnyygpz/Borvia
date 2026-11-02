class_name RuleCard
extends PanelContainer

@onready var label_title: Label = $MarginCard/VBoxCard/LabelTitle
@onready var label_description: Label = $MarginCard/VBoxCard/LabelDescription


func setup(title_text: String, description_text: String) -> void:
	if label_title:
		label_title.text = title_text
	if label_description:
		label_description.text = description_text
