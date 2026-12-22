package com.workflowtamizha.selavudiary

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.InputType
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.*
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.*

// Selavu Diary for Android — original free money diary. Own name, design and code.
// No login, no payments, no network, no tracking. Data stays on device.

data class Tx(val title: String, val amount: Double, val income: Boolean,
              val category: String, val account: String, val time: Long)

class MainActivity : Activity() {
    private val items = mutableListOf<Tx>()
    private lateinit var balanceText: TextView
    private lateinit var incomeText: TextView
    private lateinit var expenseText: TextView
    private lateinit var budgetText: TextView
    private lateinit var budgetFill: View
    private lateinit var budgetTrack: LinearLayout
    private lateinit var statsText: TextView
    private lateinit var listBox: LinearLayout
    private lateinit var titleInput: EditText
    private lateinit var amountInput: EditText
    private lateinit var categorySpinner: Spinner
    private lateinit var accountSpinner: Spinner
    private val categories = listOf("Food", "Groceries", "Travel", "Bills", "Shopping",
        "Health", "Education", "Entertainment", "Rent", "Salary", "Business", "Freelance", "Other")
    private val accounts = listOf("Cash", "UPI", "Bank", "Card", "Wallet")
    private val monthlyBudget = 30000.0

    // Original palette — deep indigo night with teal / violet / pink / amber accents.
    private fun rgb(r: Int, g: Int, b: Int) = Color.rgb(r, g, b)
    private val ink = rgb(11, 16, 38)
    private val white70 = Color.argb(179, 255, 255, 255)
    private val white55 = Color.argb(140, 255, 255, 255)
    private val mint = rgb(52, 211, 153)
    private val coral = rgb(251, 113, 133)
    private val cyan = rgb(34, 211, 238)
    private val amber = rgb(245, 158, 11)

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    private fun gradient(colors: IntArray, radiusDp: Int,
                         orientation: GradientDrawable.Orientation = GradientDrawable.Orientation.TL_BR): GradientDrawable =
        GradientDrawable(orientation, colors).apply { cornerRadius = dp(radiusDp).toFloat() }

    private fun glass(radiusDp: Int = 22): GradientDrawable =
        GradientDrawable(GradientDrawable.Orientation.TL_BR,
            intArrayOf(Color.argb(38, 255, 255, 255), Color.argb(18, 255, 255, 255))).apply {
            cornerRadius = dp(radiusDp).toFloat()
            setStroke(dp(1), Color.argb(64, 255, 255, 255))
        }

    private fun whiteGlass(radiusDp: Int = 20): GradientDrawable =
        GradientDrawable(GradientDrawable.Orientation.TL_BR,
            intArrayOf(Color.argb(242, 255, 255, 255), Color.argb(224, 238, 242, 255))).apply {
            cornerRadius = dp(radiusDp).toFloat()
            setStroke(dp(1), Color.argb(90, 255, 255, 255))
        }

    private fun categoryColor(c: String): Int = when (c) {
        "Food" -> rgb(249, 115, 22); "Groceries" -> rgb(34, 197, 94)
        "Travel" -> rgb(56, 189, 248); "Bills" -> rgb(234, 179, 8)
        "Shopping" -> rgb(236, 72, 153); "Health" -> rgb(244, 63, 94)
        "Education" -> rgb(99, 102, 241); "Entertainment" -> rgb(192, 132, 252)
        "Rent" -> rgb(45, 212, 191); "Salary" -> rgb(16, 185, 129)
        "Business" -> rgb(96, 165, 250); "Freelance" -> rgb(34, 211, 238)
        else -> rgb(148, 163, 184)
    }

    private fun label(text: String, size: Float, color: Int, bold: Boolean = false): TextView =
        TextView(this).apply {
            this.text = text; textSize = size; setTextColor(color)
            if (bold) setTypeface(typeface, Typeface.BOLD)
            includeFontPadding = false
        }

    private fun card(paddingDp: Int = 18): LinearLayout = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        setPadding(dp(paddingDp), dp(paddingDp), dp(paddingDp), dp(paddingDp))
        background = glass(24)
        layoutParams = LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT
        ).apply { bottomMargin = dp(14) }
        elevation = dp(6).toFloat()
    }

    private fun sectionTitle(text: String, trailing: String = ""): LinearLayout =
        LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(2), dp(10), dp(2), dp(10))
            addView(label(text, 19f, Color.WHITE, true).apply {
                layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
            })
            if (trailing.isNotEmpty()) addView(label(trailing, 12f, white70, true).apply {
                setPadding(dp(10), dp(5), dp(10), dp(5))
                background = gradient(intArrayOf(Color.argb(36, 255, 255, 255), Color.argb(24, 255, 255, 255)), 20)
            })
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        load()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(28), dp(18), dp(32))
            background = GradientDrawable(GradientDrawable.Orientation.TL_BR, intArrayOf(
                rgb(7, 11, 30), rgb(19, 16, 56), rgb(11, 43, 51), rgb(42, 16, 48)))
        }
        val scroll = ScrollView(this).apply { isFillViewport = true }
        scroll.addView(root)
        setContentView(scroll)

        // Header
        root.addView(LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
            addView(TextView(this@MainActivity).apply {
                text = "₹"; textSize = 22f; gravity = Gravity.CENTER
                setTextColor(Color.WHITE); setTypeface(typeface, Typeface.BOLD)
                background = gradient(intArrayOf(rgb(20, 184, 166), rgb(124, 58, 237), rgb(219, 39, 119)), 16)
                layoutParams = LinearLayout.LayoutParams(dp(48), dp(48)).apply { rightMargin = dp(12) }
                elevation = dp(8).toFloat()
            })
            addView(LinearLayout(this@MainActivity).apply {
                orientation = LinearLayout.VERTICAL
                addView(label("Selavu Diary", 27f, Color.WHITE, true))
                addView(label("Free money diary  •  No login  •  No payments", 12.5f, white70).apply {
                    setPadding(0, dp(4), 0, 0)
                })
            })
        })
        root.addView(Space(this).apply { layoutParams = LinearLayout.LayoutParams(1, dp(18)) })

        // Hero balance card
        val hero = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(22), dp(22), dp(22), dp(22))
            background = gradient(intArrayOf(rgb(15, 118, 110), rgb(37, 99, 235), rgb(124, 58, 237), rgb(219, 39, 119)), 30)
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(14) }
            elevation = dp(14).toFloat()
        }
        hero.addView(label("✦  SELAVU DIARY", 11f, Color.argb(230, 255, 255, 255), true))
        hero.addView(label("Total balance", 14f, Color.argb(217, 255, 255, 255)).apply {
            setPadding(0, dp(14), 0, dp(2))
        })
        balanceText = label("₹0", 40f, Color.WHITE, true)
        hero.addView(balanceText)
        val pillRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(16), 0, 0)
        }
        incomeText = heroPill("↓  Income", mint)
        expenseText = heroPill("↑  Expense", rgb(253, 186, 116))
        pillRow.addView(incomeText.apply {
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                .apply { rightMargin = dp(10) }
        })
        pillRow.addView(expenseText.apply {
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        })
        hero.addView(pillRow)
        root.addView(hero)

        // Budget card with gradient bar
        val budgetCard = card()
        budgetCard.addView(LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
            addView(label("◎  Monthly budget", 16f, Color.WHITE, true).apply {
                layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
            })
            addView(label("₹${fmt(monthlyBudget)}", 14f, cyan, true))
        })
        budgetTrack = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            background = gradient(intArrayOf(Color.argb(40, 255, 255, 255), Color.argb(40, 255, 255, 255)), 20)
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(12)).apply { topMargin = dp(14) }
        }
        budgetFill = View(this).apply {
            background = gradient(intArrayOf(rgb(34, 211, 238), rgb(20, 184, 166), rgb(52, 211, 153)), 20,
                GradientDrawable.Orientation.LEFT_RIGHT)
        }
        budgetTrack.addView(budgetFill)
        budgetCard.addView(budgetTrack)
        budgetText = label("", 13f, white70).apply { setPadding(0, dp(10), 0, 0) }
        budgetCard.addView(budgetText)
        root.addView(budgetCard)

        // Stats glass card
        val statsCard = card()
        statsCard.addView(label("This month at a glance", 16f, Color.WHITE, true))
        statsText = label("", 14f, Color.argb(230, 255, 255, 255)).apply {
            setPadding(0, dp(10), 0, 0); setLineSpacing(dp(4).toFloat(), 1f)
        }
        statsCard.addView(statsText)
        root.addView(statsCard)

        // Add-entry card
        root.addView(sectionTitle("Add entry"))
        val form = card()
        titleInput = styledInput("Title (e.g. Groceries)", false)
        amountInput = styledInput("Amount  ₹", true)
        form.addView(fieldLabel("Title")); form.addView(titleInput)
        form.addView(fieldLabel("Amount")); form.addView(amountInput)
        categorySpinner = styledSpinner(categories)
        accountSpinner = styledSpinner(accounts)
        form.addView(fieldLabel("Category")); form.addView(categorySpinner)
        form.addView(fieldLabel("Account")); form.addView(accountSpinner)

        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(16), 0, 0)
        }
        row.addView(gradientButton("↑  Add Expense",
            intArrayOf(rgb(245, 158, 11), rgb(249, 115, 22), rgb(251, 113, 133))) { addTx(false) }.apply {
            layoutParams = LinearLayout.LayoutParams(0, dp(54), 1f).apply { rightMargin = dp(10) }
        })
        row.addView(gradientButton("↓  Add Income",
            intArrayOf(rgb(52, 211, 153), rgb(20, 184, 166))) { addTx(true) }.apply {
            layoutParams = LinearLayout.LayoutParams(0, dp(54), 1f)
        })
        form.addView(row)
        root.addView(form)

        // Actions
        val actions = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        actions.addView(gradientButton("Export CSV  ↗",
            intArrayOf(rgb(34, 211, 238), rgb(124, 58, 237), rgb(236, 72, 153))) { exportCsv() }.apply {
            layoutParams = LinearLayout.LayoutParams(0, dp(50), 1f).apply { rightMargin = dp(10) }
        })
        actions.addView(Button(this).apply {
            text = "Delete All"; textSize = 14f; isAllCaps = false
            setTextColor(coral); setTypeface(typeface, Typeface.BOLD)
            background = GradientDrawable(GradientDrawable.Orientation.TL_BR,
                intArrayOf(Color.argb(36, 251, 113, 133), Color.argb(24, 251, 113, 133))).apply {
                cornerRadius = dp(18).toFloat(); setStroke(dp(1), Color.argb(115, 251, 113, 133))
            }
            layoutParams = LinearLayout.LayoutParams(0, dp(50), 1f)
            setOnClickListener {
                items.clear(); save(); render()
                Toast.makeText(this@MainActivity, "All entries deleted", Toast.LENGTH_SHORT).show()
            }
        })
        root.addView(actions)

        root.addView(sectionTitle("History", "long-press to delete"))
        listBox = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        root.addView(listBox)
        render()
    }

    private fun heroPill(prefix: String, accent: Int): TextView = TextView(this).apply {
        text = prefix; textSize = 14f; setTextColor(Color.WHITE)
        setTypeface(typeface, Typeface.BOLD)
        setPadding(dp(14), dp(12), dp(14), dp(12))
        background = GradientDrawable(GradientDrawable.Orientation.TL_BR,
            intArrayOf(Color.argb(56, 255, 255, 255), Color.argb(36, 255, 255, 255))).apply {
            cornerRadius = dp(18).toFloat(); setStroke(dp(1), Color.argb(64, 255, 255, 255))
        }
        tag = accent
    }

    private fun fieldLabel(text: String): TextView =
        label(text.uppercase(Locale.ENGLISH), 11f, white55, true).apply {
            setPadding(dp(2), dp(12), 0, dp(6))
        }

    private fun styledInput(hintText: String, numeric: Boolean): EditText = EditText(this).apply {
        hint = hintText; textSize = 16f
        setTextColor(ink); setHintTextColor(rgb(148, 163, 184))
        setPadding(dp(16), dp(14), dp(16), dp(14))
        background = whiteGlass(18)
        if (numeric) inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
        layoutParams = LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        elevation = dp(3).toFloat()
    }

    private fun styledSpinner(values: List<String>): Spinner = Spinner(this).apply {
        adapter = ArrayAdapter(this@MainActivity, android.R.layout.simple_spinner_dropdown_item, values)
        setPadding(dp(14), dp(10), dp(14), dp(10))
        background = whiteGlass(18)
        layoutParams = LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        elevation = dp(3).toFloat()
    }

    private fun gradientButton(text: String, colors: IntArray, onClick: () -> Unit): Button =
        Button(this).apply {
            this.text = text; textSize = 15f; isAllCaps = false
            setTextColor(Color.WHITE); setTypeface(typeface, Typeface.BOLD)
            background = gradient(colors, 18, GradientDrawable.Orientation.LEFT_RIGHT)
            elevation = dp(8).toFloat()
            setOnClickListener { onClick() }
        }

    private fun addTx(income: Boolean) {
        val title = titleInput.text.toString().trim()
        val amount = amountInput.text.toString().toDoubleOrNull() ?: 0.0
        if (title.isEmpty() || amount <= 0) {
            Toast.makeText(this, "Title and amount podunga", Toast.LENGTH_SHORT).show()
            return
        }
        items.add(0, Tx(title, amount, income,
            categorySpinner.selectedItem.toString(),
            accountSpinner.selectedItem.toString(),
            System.currentTimeMillis()))
        titleInput.text.clear(); amountInput.text.clear()
        save(); render()
    }

    private fun render() {
        val cal = Calendar.getInstance()
        val month = cal.get(Calendar.MONTH); val year = cal.get(Calendar.YEAR)
        fun inMonth(t: Tx): Boolean {
            val c = Calendar.getInstance(); c.timeInMillis = t.time
            return c.get(Calendar.MONTH) == month && c.get(Calendar.YEAR) == year
        }
        val balance = items.sumOf { if (it.income) it.amount else -it.amount }
        val inc = items.filter { it.income && inMonth(it) }.sumOf { it.amount }
        val exp = items.filter { !it.income && inMonth(it) }.sumOf { it.amount }
        val left = monthlyBudget - exp
        val byCategory = items.filter { !it.income && inMonth(it) }
            .groupBy { it.category }
            .mapValues { e -> e.value.sumOf { it.amount } }
            .entries.sortedByDescending { it.value }
            .joinToString("\n") { "●  ${it.key}   ₹${fmt(it.value)}" }
        val byAccount = accounts.joinToString("\n") { name ->
            val total = items.filter { it.account == name }
                .sumOf { if (it.income) it.amount else -it.amount }
            "●  $name   ₹${fmt(total)}"
        }

        balanceText.text = "₹${fmt(balance)}"
        incomeText.text = "↓  Income\n₹${fmt(inc)}"
        expenseText.text = "↑  Expense\n₹${fmt(exp)}"
        val fraction = if (monthlyBudget > 0) (exp / monthlyBudget).coerceIn(0.0, 1.0) else 0.0
        budgetText.text = "Spent ₹${fmt(exp)}  •  ${if (left >= 0) "₹${fmt(left)} left this month" else "₹${fmt(-left)} over budget!"}"
        budgetText.setTextColor(if (left >= 0) mint else coral)
        budgetFill.background = gradient(
            if (fraction > 0.9) intArrayOf(rgb(245, 158, 11), rgb(239, 68, 68))
            else intArrayOf(rgb(34, 211, 238), rgb(20, 184, 166), rgb(52, 211, 153)),
            20, GradientDrawable.Orientation.LEFT_RIGHT)
        budgetTrack.post {
            val w = (budgetTrack.width * fraction).toInt().coerceAtLeast(dp(12))
            budgetFill.layoutParams = LinearLayout.LayoutParams(w, ViewGroup.LayoutParams.MATCH_PARENT)
        }
        statsText.text = "Saved this month:  ₹${fmt(inc - exp)}\n\n" +
            "Top categories\n${if (byCategory.isEmpty()) "—" else byCategory}\n\n" +
            "Accounts\n$byAccount"

        listBox.removeAllViews()
        val dateFmt = SimpleDateFormat("dd MMM yyyy", Locale.ENGLISH)
        if (items.isEmpty()) {
            listBox.addView(label("No entries yet. Add your first one above.", 15f, white70).apply {
                gravity = Gravity.CENTER
                setPadding(dp(20), dp(28), dp(20), dp(28))
                background = glass(22)
            })
        }
        for (tx in items) {
            val accent = categoryColor(tx.category)
            val entry = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
                setPadding(dp(14), dp(14), dp(14), dp(14))
                background = whiteGlass(22)
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { bottomMargin = dp(10) }
                elevation = dp(5).toFloat()
            }
            entry.addView(TextView(this).apply {
                text = tx.category.take(1); textSize = 18f; gravity = Gravity.CENTER
                setTextColor(Color.WHITE); setTypeface(typeface, Typeface.BOLD)
                background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    colors = intArrayOf(accent, ink)
                    gradientType = GradientDrawable.LINEAR_GRADIENT
                    orientation = GradientDrawable.Orientation.TL_BR
                }
                layoutParams = LinearLayout.LayoutParams(dp(48), dp(48)).apply { rightMargin = dp(13) }
            })
            entry.addView(LinearLayout(this).apply {
                orientation = LinearLayout.VERTICAL
                layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                addView(label(tx.title, 16f, ink, true))
                addView(label("${tx.category}  •  ${tx.account}  •  ${dateFmt.format(Date(tx.time))}",
                    12.5f, rgb(100, 116, 139)).apply { setPadding(0, dp(4), 0, 0) })
            })
            entry.addView(label("${if (tx.income) "+" else "−"}₹${fmt(tx.amount)}", 15f,
                if (tx.income) rgb(5, 150, 105) else rgb(225, 29, 72), true).apply {
                setPadding(dp(10), dp(6), dp(10), dp(6))
                background = gradient(intArrayOf(
                    if (tx.income) Color.argb(36, 52, 211, 153) else Color.argb(36, 251, 113, 133),
                    if (tx.income) Color.argb(36, 52, 211, 153) else Color.argb(36, 251, 113, 133)), 20)
            })
            entry.setOnLongClickListener {
                items.remove(tx); save(); render()
                Toast.makeText(this, "Deleted: ${tx.title}", Toast.LENGTH_SHORT).show()
                true
            }
            listBox.addView(entry)
        }
    }

    private fun fmt(v: Double): String =
        if (v % 1.0 == 0.0) String.format(Locale.ENGLISH, "%,.0f", v)
        else String.format(Locale.ENGLISH, "%,.2f", v)

    private fun exportCsv() {
        val dateFmt = SimpleDateFormat("yyyy-MM-dd", Locale.ENGLISH)
        val sb = StringBuilder("Date,Title,Type,Category,Account,Amount\n")
        for (tx in items) {
            sb.append("${dateFmt.format(Date(tx.time))},${tx.title.replace(",", " ")}," +
                "${if (tx.income) "Income" else "Expense"},${tx.category},${tx.account},${tx.amount}\n")
        }
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, "Selavu Diary CSV")
            putExtra(Intent.EXTRA_TEXT, sb.toString())
        }
        startActivity(Intent.createChooser(intent, "Export CSV"))
    }

    private fun save() {
        val arr = JSONArray()
        for (tx in items) {
            arr.put(JSONObject().apply {
                put("title", tx.title); put("amount", tx.amount); put("income", tx.income)
                put("category", tx.category); put("account", tx.account); put("time", tx.time)
            })
        }
        getSharedPreferences("selavu", MODE_PRIVATE).edit().putString("tx", arr.toString()).apply()
    }

    private fun load() {
        val raw = getSharedPreferences("selavu", MODE_PRIVATE).getString("tx", null)
        if (raw == null) {
            val now = System.currentTimeMillis(); val day = 86400000L
            items.addAll(listOf(
                Tx("Lunch", 220.0, false, "Food", "UPI", now),
                Tx("Groceries", 1250.0, false, "Groceries", "UPI", now - day),
                Tx("Electricity bill", 840.0, false, "Bills", "UPI", now - 3 * day),
                Tx("Freelance work", 6000.0, true, "Freelance", "Bank", now - 5 * day),
                Tx("Monthly salary", 45000.0, true, "Salary", "Bank", now - 10 * day)
            ))
            save()
            return
        }
        val arr = JSONArray(raw)
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            items.add(Tx(o.getString("title"), o.getDouble("amount"), o.getBoolean("income"),
                o.getString("category"), o.getString("account"), o.getLong("time")))
        }
    }
}
