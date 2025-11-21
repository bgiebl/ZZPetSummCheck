ZZPetSummCheck
==============

A powerful ZZInfoBar plugin for Runes of Magic that provides comprehensive pet management features, including quick feeding, summoning, and automated pet care.


DESCRIPTION
-----------

ZZPetSummCheck adds a button to your ZZInfoBar that displays your pet's status and provides quick access to pet management functions.
With a single click, you can feed your pet to full and summon it, or access advanced features like bulk feeding for leveling.


FEATURES
--------

Core Features:
- Pet Status Display: Shows your pet's name and status directly on the ZZInfoBar
- Quick Feed & Summon: Left-click to automatically feed your pet to full (loyalty and hunger) and summon it
- Pet Return: Left-click when pet is summoned to return it to the stable
- Detailed Tooltip: Hover over the button to see comprehensive pet information:
  * Pet name and level
  * Summon status (summoned/stabled)
  * Loyalty and hunger levels
  * Experience points and progress to next level
  * Talent points and training points

Advanced Leveling Features:
- Miller Special Cake Leveling: Feed all Miller Special Cakes from your inventory at once
  * Each cake: 10 EP + 1 training point (cost: 3500 gold)
  * Works even if pet is already full
- Gold Egg Leveling: Feed all Gold Eggs at once
  * Each egg: 100 experience + 50 training points
- Powerful Pet Growth Potion Leveling: Feed all potions at once
  * Each potion: 1000 experience + 500 training points
- Training Cap Warning: Warns when feeding would exceed the 10,000 training point cap (can be disabled in settings)

Automation Features:
- Auto-Exchange Enhancement Potions: Automatically trade Gold Eggs for Enhancement Potions when talking to Pykesile
- Auto-Buy Pet Food: Automatically restock Nutritious Cheese and Dessert of Happiness to full stacks (99) when opening a pet shop

Customization:
- Icon Selection: Choose from a variety of icons for the status button
- Tooltip Customization: Show/hide specific details in the tooltip
- Pet Slot Selection: Track any of the 6 pet slots


REQUIREMENTS
------------

- ZZInfoBar addon (minimum build: 20140409164507)
- ZZLibrary addon (comes with ZZInfobar)
- awsmDropdown addon (comes with ZZInfoBar)


INSTALLATION
------------

1. Download the latest version of ZZPetSummCheck
2. Extract the ZZPetSummCheck folder to your Runes of Magic addons directory:
   RunesOfMagic/interface/addons/
3. Ensure you have the required dependencies installed (ZZInfoBar, ZZLibrary, AA_awsmDropdown)
4. Restart the game or reload the UI (/reloadui)
5. The button should appear on your ZZInfoBar


USAGE
-----

Basic Usage:

1. Right-click the button to open the dropdown menu
2. Select a pet slot from the "Tracked pet slot" dropdown
3. Left-click the button to:
   - Feed your pet to full (if not summoned)
   - Summon your pet (after feeding)
   - Return your pet (if already summoned)

Advanced Features:

Bulk Feeding for Leveling:

1. Right-click the button to open the dropdown menu
2. Choose one of the leveling options:
   - Miller Special Cake Leveling: Feeds all Miller Special Cakes
   - Gold Egg Leveling: Feeds all Gold Eggs
   - Powerful Pet Growth Potion Leveling: Feeds all potions
3. The addon will automatically feed all items from your inventory
4. A summary message will show how many items were fed

Auto-Exchange Enhancement Potions:

1. Right-click the button
2. Enable "Auto-exchange Enhancement Potions" in the dropdown
3. When talking to Pykesile, Gold Eggs will automatically be exchanged for Enhancement Potions

Auto-Buy Pet Food:

1. Open the settings menu (click the addon in AddonManager)
2. Enable "Auto-buy pet food"
3. When opening a pet shop, the addon will automatically buy:
   - Nutritious Cheese (up to 99)
   - Dessert of Happiness (up to 99)

Customization:

Change Icon:

1. Right-click the button
2. Select "Choose icon" from the dropdown
3. Browse through available icons and click to select

Customize Tooltip:

1. Right-click the button
2. Select "Tooltip details" from the dropdown
3. Toggle which information to display:
   - Pet name
   - Level
   - Summon status
   - Loyalty
   - Hunger
   - Experience
   - Talent points
   - Training points


CONFIGURATION
-------------

Access the settings by clicking on the addon in the AddonManager or by right-clicking the button.

Available Settings:

- Pet Status: Enable/disable the button
- Tracked Pet Slot: Select which pet slot (1-6) to monitor
- Show Auto-Exchange Toggle: Show/hide the auto-exchange option in the dropdown
- Skip Training Cap Warning: Automatically proceed when feeding would exceed the training cap
- Auto-Buy Pet Food: Enable automatic pet food purchasing


SUPPORTED LANGUAGES
-------------------

- English (BASE)
- German (DE)
- Italian (IT) (Automatically translated)
- French (FR) (Automatically translated)
- Spanish (ES) (Automatically translated)
- Portuguese (PT) (Automatically translated)
- Polish (PL) (Automatically translated)


TROUBLESHOOTING
---------------

Button Not Appearing:
- Ensure ZZInfoBar is installed and enabled
- Check that ZZInfoBar build number is at least 20140409164507
- Verify all dependencies are loaded

Feeding Not Working:
- Ensure you have the required food items in your inventory
- Check that the selected pet slot contains a pet
- Verify the pet is not already at maximum loyalty/hunger (if trying to feed)

Icon Menu Issues:
- If the icon menu closes immediately, try closing any open dropdown menus first
- Ensure the icon menu XML file is properly loaded


CREDITS
-------

Author: Xcalmx
Special Thanks to Yuukaa96 for granting the usage of the original PetSummCheck code.
Translator: Xcalmx


LICENSE
-------

This addon is released under different licenses:
Everything outside of the icon_sel directory is being released under the MIT license.
While the content of this directory is being released with all rights reserved.



DISCLAIMER
----------

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.


VERSION
-------

Current Version: 1.0.0


SUPPORT
-------

For issues, suggestions, or contributions please refer to the curseforge page (https://www.curseforge.com/rom/addons/zzpetsummcheck) or contact the author there.

