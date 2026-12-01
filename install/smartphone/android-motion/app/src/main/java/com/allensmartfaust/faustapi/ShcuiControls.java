package com.allensmartfaust.faustapi;

import android.app.AlertDialog;
import android.text.InputType;
import android.view.View;
import android.widget.EditText;

import com.DspFaust.DspFaust;
import java.util.ArrayList;

/** Connects SHCUI presentation and editors to the generated static DSP. */
final class ShcuiControls {
    private final MainActivity activity;
    private final DspFaust dsp;
    private final ArrayList<CustomButton> controls = new ArrayList<>();
    private AlertDialog editor;
    private boolean active;

    ShcuiControls(MainActivity activity, DspFaust dsp) {
        this.activity = activity;
        this.dsp = dsp;
    }

    View add(CustomButton button, int index) {
        controls.add(button);
        String type = button.customButtonType;
        String style = dsp.getMetadata(index, "style");
        String unit = dsp.getMetadata(index, "unit");
        button.setMeterStyle(ShcuiStyle.parse(type, style), unit);
        ShcuiStyleDescriptor descriptor = ShcuiStyleDescriptor.parse(style);
        float min = dsp.getParamMin(index);
        float max = dsp.getParamMax(index);

        View surface = button;
        if (descriptor.fits(type)) {
            switch (descriptor.kind) {
                case "radio":
                    if (descriptor.optionsFit(min, max)) {
                        surface = button.createRadioSurface(descriptor, value -> write(button, (float)value));
                    }
                    break;
                case "menu":
                    if (descriptor.optionsFit(min, max)) {
                        button.configureMenu(descriptor, () -> showMenu(button, descriptor));
                    }
                    break;
                case "knob":
                    String scale = dsp.getMetadata(index, "scale");
                    ShcuiNumberPolicy policy = numberPolicy(button);
                    if (policy != null && (scale == null || scale.trim().isEmpty() || scale.trim().equals("lin"))) {
                        button.configureKnob(min, max, unit,
                                position -> write(button, (float)policy.edit(Double.toString(
                                        min + position * ((double)max - min)))),
                                () -> editNumber(button));
                    }
                    break;
            }
        }
        if (type.equals("nentry")) {
            button.setNumberAction(direction -> {
                if (direction == 0) {
                    editNumber(button);
                    return;
                }
                ShcuiNumberPolicy policy = numberPolicy(button);
                if (policy == null || !current(button)) return;
                try {
                    write(button, (float)policy.increment(dsp.getParamValue(button.pathForButton), direction));
                } catch (IllegalArgumentException ignored) {
                    // The DSP can publish a non-finite value independently of the editor.
                }
            });
        }
        refresh(button);
        return surface;
    }

    boolean current(CustomButton button) {
        return active && dsp == MainActivity.dspFaust && dsp.isRunning()
                && controls.contains(button) && activity.touchUItabView != null
                && button.shcuiTab.equals(activity.touchUItabView.getSelectedTab());
    }

    private ShcuiNumberPolicy numberPolicy(CustomButton button) {
        try {
            return new ShcuiNumberPolicy(dsp.getParamMin(button.pathForButton),
                    dsp.getParamMax(button.pathForButton), dsp.getParamStep(button.paramIndex()));
        } catch (IllegalArgumentException invalid) {
            return null;
        }
    }

    private void write(CustomButton button, float value) {
        if (!current(button) || !ShcuiNumberPolicy.isFinite(value)) return;
        dsp.setParamValue(button.pathForButton, value);
        activity.remoteGesture(button.pathForButton, value);
        refresh(button);
    }

    void refresh() {
        if (!active || dsp != MainActivity.dspFaust || !dsp.isRunning() || activity.touchUItabView == null) return;
        String tab = activity.touchUItabView.getSelectedTab();
        for (CustomButton button : controls) if (button.shcuiTab.equals(tab)) refresh(button);
    }

    private void refresh(CustomButton button) {
        boolean meter = button.customButtonType.endsWith("bargraph");
        String path = button.pathForButton;
        float value = dsp.getParamValue(path);
        if (meter) value = activity.remoteMeter(path, value);
        if (!ShcuiNumberPolicy.isFinite(value)) return;
        if (button.hasMenuStyle()) button.displayMenuValue(value);
        else if (button.hasRadioStyle()) button.displayRadioValue(value);
        else if (button.hasKnobStyle()) button.displayKnobValue(value);
        else if (button.customButtonType.equals("nentry")) button.displayNumber(value);
        else if (meter) {
            float min = dsp.getParamMin(path), max = dsp.getParamMax(path);
            button.updateStyledMeter(value, min, max);
            float normalized = max > min ? (value - min) / (max - min) : 0;
            if (button.customButtonType.equals("hbargraph")) button.updateVumeterXButton(normalized);
            else button.updateVumeterYButton(normalized);
        } else {
            switch (button.customButtonType) {
                case "checkbox":
                case "button":
                    button.displayGateValue(value >= 0.5f);
                    break;
                case "hslider":
                case "vslider":
                    button.displaySliderValue(normalizedValue(path, value));
                    break;
                case "pad":
                    String x = path + "_X";
                    String y = path + "_Y";
                    button.displayPadValue(value >= 0.5f,
                            normalizedValue(x, dsp.getParamValue(x)),
                            normalizedValue(y, dsp.getParamValue(y)));
                    break;
            }
        }
    }

    private float normalizedValue(String path, float value) {
        float min = dsp.getParamMin(path);
        float max = dsp.getParamMax(path);
        return max > min && ShcuiNumberPolicy.isFinite(value)
                ? Math.max(0, Math.min(1, (value - min) / (max - min))) : 0;
    }

    private void showMenu(CustomButton button, ShcuiStyleDescriptor descriptor) {
        if (!current(button) || editor != null) return;
        String[] labels = new String[descriptor.options.size()];
        for (int index = 0; index < labels.length; index++) labels[index] = descriptor.options.get(index).label;
        showEditor(new AlertDialog.Builder(activity).setTitle(button.getDisplayName())
                .setItems(labels, (dialog, choice) -> write(button, (float)descriptor.options.get(choice).value))
                .setNegativeButton(android.R.string.cancel, null).create());
    }

    private void editNumber(CustomButton button) {
        ShcuiNumberPolicy policy = numberPolicy(button);
        if (!current(button) || editor != null || policy == null) return;
        EditText field = new EditText(activity);
        field.setSingleLine(true);
        field.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        field.setText(Float.toString(dsp.getParamValue(button.pathForButton)));
        field.setSelectAllOnFocus(true);
        field.setContentDescription(button.getDisplayName());
        AlertDialog dialog = new AlertDialog.Builder(activity).setTitle(button.getDisplayName())
                .setView(field).setNegativeButton(android.R.string.cancel, null)
                .setPositiveButton(android.R.string.ok, null).create();
        showEditor(dialog);
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(view -> {
            if (!current(button)) {
                dialog.dismiss();
                return;
            }
            try {
                write(button, (float)policy.edit(field.getText().toString()));
                dialog.dismiss();
            } catch (IllegalArgumentException invalid) {
                field.setError(invalid.getMessage());
            }
        });
    }

    private void showEditor(AlertDialog dialog) {
        editor = dialog;
        dialog.setOnDismissListener(ignored -> { if (editor == dialog) editor = null; });
        dialog.show();
    }

    void cancelInput() {
        if (editor != null) {
            AlertDialog dialog = editor;
            editor = null;
            dialog.dismiss();
        }
        for (CustomButton button : controls) button.cancelInput();
    }

    void setActive(boolean active) {
        if (!active) cancelInput();
        this.active = active;
    }
}
